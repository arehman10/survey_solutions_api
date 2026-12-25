package org.worldbank.suso;

import com.sun.net.httpserver.HttpsConfigurator;
import com.sun.net.httpserver.HttpsServer;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.InetSocketAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyStore;
import java.util.Base64;
import java.util.Locale;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;
import javax.net.ssl.KeyManagerFactory;
import javax.net.ssl.SSLContext;
import javax.net.ssl.TrustManagerFactory;

/** Real loopback CONNECT routes. Arguments: test PKCS12, enabled|blocked.
 * Run in separate JVMs with jdk.http.auth.tunneling.disabledSchemes empty and
 * Basic respectively; never changes the user's JVM security configuration.
 */
public final class HttpProxyRegressionTest {
    private static int checks;

    public static void main(String[] args) throws Exception {
        if (args.length != 2) throw new IllegalArgumentException("test.p12 enabled|blocked");
        boolean basicEnabled = "enabled".equals(args[1]);
        char[] password = "suso-test-only".toCharArray();
        KeyStore keys = KeyStore.getInstance("PKCS12");
        try (InputStream in = Files.newInputStream(Path.of(args[0]))) { keys.load(in, password); }
        KeyManagerFactory km = KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm());
        km.init(keys, password);
        TrustManagerFactory tm = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm());
        tm.init(keys);
        SSLContext tls = SSLContext.getInstance("TLS");
        tls.init(km.getKeyManagers(), tm.getTrustManagers(), null);
        SSLContext original = SSLContext.getDefault();
        HttpsServer origin = HttpsServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        origin.setHttpsConfigurator(new HttpsConfigurator(tls));
        AtomicInteger calls = new AtomicInteger();
        AtomicReference<String> originAuth = new AtomicReference<>();
        AtomicReference<String> leakedProxyAuth = new AtomicReference<>();
        origin.createContext("/file", exchange -> {
            calls.incrementAndGet();
            originAuth.set(exchange.getRequestHeaders().getFirst("Authorization"));
            leakedProxyAuth.set(exchange.getRequestHeaders().getFirst("Proxy-Authorization"));
            byte[] body = "through-verified-tls-proxy".getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().set("Connection", "close");
            exchange.sendResponseHeaders(200, body.length);
            exchange.getResponseBody().write(body);
            exchange.close();
        });
        origin.start();
        try (ConnectProxy open = new ConnectProxy(origin.getAddress().getPort(), false);
             ConnectProxy authenticated = new ConnectProxy(origin.getAddress().getPort(), true)) {
            SSLContext.setDefault(tls);
            String url = "https://localhost:" + origin.getAddress().getPort() + "/file";
            Http.Result routed = request(url, open.port(), "", "");
            check(routed.error == null && routed.status == 200
                    && "through-verified-tls-proxy".equals(routed.body), "plain CONNECT failed: " + routed.error);
            check(open.tunnels.get() == 1 && calls.get() == 1, "proxyHost/proxyPort did not route CONNECT");
            check("Bearer origin-only".equals(originAuth.get()), "origin Authorization missing");
            check(leakedProxyAuth.get() == null && !open.originCredentialLeak, "credentials crossed proxy/origin boundary");

            int before = calls.get();
            Http.Result missing = request(url, authenticated.port(), "", "");
            check(missing.status == 407 || missing.error != null, "missing proxy credentials accepted");
            check(authenticated.challenges.get() >= 1 && calls.get() == before, "unauthenticated proxy reached origin");

            Http.Result valid = request(url, authenticated.port(), "qa-proxy", "test-proxy-password");
            if (basicEnabled) {
                check(valid.error == null && valid.status == 200, "correct proxy credentials failed: " + valid.error);
                check(authenticated.tunnels.get() == 1 && calls.get() == before + 1, "authenticated tunnel not used");
                check("Bearer origin-only".equals(originAuth.get()) && leakedProxyAuth.get() == null,
                        "proxy credentials replaced/leaked into origin auth: Authorization=" + originAuth.get()
                        + ", Proxy-Authorization=" + leakedProxyAuth.get());
                Http.Result upload = Http.requestBytes("POST", url, "Bearer origin-only",
                        "test-upload".getBytes(StandardCharsets.UTF_8), "application/octet-stream",
                        "application/json", 2000, 4000, "127.0.0.1", authenticated.port(),
                        "qa-proxy", "test-proxy-password", false);
                check(upload.status == 200 && upload.error == null, "byte upload through authenticated proxy failed");
                check("Bearer origin-only".equals(originAuth.get()) && leakedProxyAuth.get() == null,
                        "byte upload lost origin authentication or leaked proxy authentication");
            } else {
                check(valid.status == 407 || valid.error != null, "disabled Basic tunneling policy bypassed");
                check(authenticated.tunnels.get() == 0 && calls.get() == before, "disabled auth reached origin");
            }
            before = calls.get();
            for (String[] credentials : new String[][]{{"qa-proxy", "wrong-password"}, {"wrong-user", "test-proxy-password"}}) {
                Http.Result rejected = request(url, authenticated.port(), credentials[0], credentials[1]);
                check(rejected.status == 407 || rejected.error != null, "incorrect proxy credentials accepted");
                check(calls.get() == before, "incorrect credentials reused authenticated tunnel");
            }
            if (basicEnabled) {
                Http.Result recovered = request(url, authenticated.port(), "qa-proxy", "test-proxy-password");
                check(recovered.status == 200 && recovered.error == null && calls.get() == before + 1,
                        "correct credentials did not recover after rejected credentials");
            }
            check(!authenticated.originCredentialLeak, "origin bearer credential leaked in CONNECT request");
            check(open.failure.get() == null && authenticated.failure.get() == null,
                    "proxy fixture rejected request: " + open.failure.get() + " " + authenticated.failure.get());
            System.out.println("PASS HttpProxyRegressionTest (" + args[1] + "): " + checks
                    + " assertions; open CONNECT=" + open.tunnels.get()
                    + ", authenticated CONNECT=" + authenticated.tunnels.get()
                    + ", auth challenges=" + authenticated.challenges.get());
        } finally {
            SSLContext.setDefault(original);
            origin.stop(0);
        }
    }

    private static Http.Result request(String url, int port, String user, String password) {
        return Http.request("GET", url, "Bearer origin-only", "", "", "application/json",
                2000, 4000, "127.0.0.1", port, user, password, false, "");
    }

    private static void check(boolean value, String message) {
        checks++;
        if (!value) throw new AssertionError(message);
    }

    private static final class ConnectProxy implements AutoCloseable {
        private final ServerSocket listener;
        private final int originPort;
        private final boolean requireAuth;
        private final ExecutorService workers = Executors.newCachedThreadPool();
        private final Set<Socket> sockets = ConcurrentHashMap.newKeySet();
        private final AtomicInteger tunnels = new AtomicInteger();
        private final AtomicInteger challenges = new AtomicInteger();
        private final AtomicReference<String> failure = new AtomicReference<>();
        private volatile boolean originCredentialLeak;

        ConnectProxy(int originPort, boolean requireAuth) throws IOException {
            this.originPort = originPort;
            this.requireAuth = requireAuth;
            listener = new ServerSocket();
            listener.bind(new InetSocketAddress("127.0.0.1", 0));
            workers.submit(() -> {
                while (!listener.isClosed()) {
                    try {
                        Socket client = listener.accept();
                        sockets.add(client);
                        workers.submit(() -> handle(client));
                    } catch (IOException stopped) {
                        if (!listener.isClosed()) failure.compareAndSet(null, "accept failed");
                    }
                }
            });
        }

        int port() { return listener.getLocalPort(); }

        private void handle(Socket client) {
            try (Socket connection = client) {
                connection.setSoTimeout(6000);
                InputStream input = connection.getInputStream();
                ByteArrayOutputStream headers = new ByteArrayOutputStream();
                int tail = 0;
                while (headers.size() < 32768) {
                    int value = input.read();
                    if (value < 0) return;
                    headers.write(value);
                    tail = (tail << 8) | value;
                    if (tail == 0x0d0a0d0a) break;
                }
                String request = headers.toString(StandardCharsets.ISO_8859_1);
                if (!request.startsWith("CONNECT localhost:" + originPort + " HTTP/1.1\r\n")) {
                    failure.compareAndSet(null, "unexpected CONNECT destination");
                    return;
                }
                String lower = request.toLowerCase(Locale.ROOT);
                originCredentialLeak |= lower.contains("\r\nauthorization:");
                String expected = "Basic " + Base64.getEncoder().encodeToString(
                        "qa-proxy:test-proxy-password".getBytes(StandardCharsets.ISO_8859_1));
                boolean authorized = false;
                for (String line : request.split("\r\n")) {
                    int colon = line.indexOf(':');
                    if (colon > 0 && line.substring(0, colon).equalsIgnoreCase("Proxy-Authorization"))
                        authorized = expected.equals(line.substring(colon + 1).trim());
                }
                if (requireAuth && !authorized) {
                    challenges.incrementAndGet();
                    connection.getOutputStream().write(("HTTP/1.1 407 Proxy Authentication Required\r\n"
                            + "Proxy-Authenticate: Basic realm=\"suso-qa\"\r\n"
                            + "Content-Length: 0\r\nConnection: close\r\n\r\n").getBytes(StandardCharsets.US_ASCII));
                    return;
                }
                try (Socket upstream = new Socket()) {
                    // Only the known loopback server is reachable, regardless of supplied headers.
                    upstream.connect(new InetSocketAddress("127.0.0.1", originPort), 2000);
                    upstream.setSoTimeout(6000);
                    tunnels.incrementAndGet();
                    connection.getOutputStream().write("HTTP/1.1 200 Connection Established\r\n\r\n".getBytes(StandardCharsets.US_ASCII));
                    workers.submit(() -> {
                        try { input.transferTo(upstream.getOutputStream()); }
                        catch (IOException ended) { /* peer closed the tunnel */ }
                    });
                    upstream.getInputStream().transferTo(connection.getOutputStream());
                }
            } catch (IOException ended) { /* request deadline or peer closed */ }
            finally { sockets.remove(client); }
        }

        @Override public void close() throws IOException {
            listener.close();
            for (Socket socket : sockets) socket.close();
            workers.shutdownNow();
        }
    }
}
