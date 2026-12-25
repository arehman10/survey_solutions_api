package org.worldbank.suso;

import com.stata.sfi.Data;
import com.stata.sfi.Macro;
import com.stata.sfi.SFIToolkit;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Base64;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * Bridge between Stata and the Survey Solutions REST API.
 *
 * <p>Entry point: {@code javacall org.worldbank.suso.Stata run , classpath("suso.jar")}.</p>
 *
 * <p>All input/output crosses the boundary through global macros named {@code SUSO_*}, which the
 * {@code suso.ado} program sets before the call and scrubs (especially the password) afterwards.
 * This avoids any ambiguity about macro scope during {@code javacall}.</p>
 *
 * <h3>Inputs (globals)</h3>
 * SUSO_BASE, SUSO_WS, SUSO_PATHBASE (path prefix, usually "/{ws}"; empty = server root),
 * SUSO_PATH, SUSO_METHOD, SUSO_QUERY, SUSO_BODY_REQ, SUSO_CTYPE, SUSO_ACCEPT,
 * SUSO_AUTHTYPE (basic|bearer), SUSO_USER, SUSO_PWD, SUSO_TOKEN,
 * SUSO_CONNTO, SUSO_READTO, SUSO_PROXYHOST, SUSO_PROXYPORT, SUSO_PROXYUSER, SUSO_PROXYPWD,
 * SUSO_INSECURE, SUSO_SAVEFILE, SUSO_TODATA, SUSO_ARRAYKEY, SUSO_VERBOSE,
 * SUSO_DESTRUCTIVE, SUSO_ALLOW_DESTRUCTIVE.
 *
 * <h3>Outputs (globals)</h3>
 * SUSO_RC ("0"=ok), SUSO_HTTP, SUSO_MSG, SUSO_BODY, SUSO_NOBS, SUSO_NVARS,
 * SUSO_TOTALCOUNT, SUSO_LIMIT, SUSO_OFFSET, SUSO_SAVED, SUSO_BYTES,
 * SUSO_DATECOLS (varnames to convert to %tc), SUSO_FKEYS + SUSO_F_&lt;position in FKEYS&gt; (flattened scalars).
 */
public final class Stata {

    /** Backend identifier checked by suso.ado before parsing questionnaire metadata. */
    private static final String BACKEND_BUILD = "1.8.0";

    // Restored from the shipped backend: Stata's working directory can differ from the JVM's.
    private static Path resolvePath(String file, String cwd) {
        String cleaned = cleanPath(file);
        if (cleaned.isEmpty()) throw new IllegalArgumentException("file path is blank");
        Path path = Path.of(cleaned);
        if (!path.isAbsolute()) {
            String cleanedCwd = cleanPath(cwd);
            Path base = cleanedCwd.isEmpty() ? Path.of("").toAbsolutePath() : Path.of(cleanedCwd);
            if (!base.isAbsolute()) base = base.toAbsolutePath();
            path = base.resolve(path);
        }
        return path.normalize().toAbsolutePath();
    }

    private static String cleanPath(String path) {
        if (path == null) return "";
        String value = path.trim();
        if (value.length() >= 2 && ((value.startsWith("\"") && value.endsWith("\""))
                || (value.startsWith("'") && value.endsWith("'")))) {
            value = value.substring(1, value.length() - 1).trim();
        }
        return value.replace('\\', '/');
    }

    /** Parse a Survey Solutions HTML questionnaire into the CSV consumed by suso.ado. */
    public static int qxmeta(String[] args) {
        try {
            setG("SUSO_JARBUILD", BACKEND_BUILD);
            String file = g("SUSO_QX_FILE"), output = g("SUSO_QX_OUT"), cwd = g("SUSO_QX_CWD");
            if (file.trim().isEmpty()) {
                setG("SUSO_QX_RC", "1"); setG("SUSO_QX_MSG", "questionnaire path is blank"); return 0;
            }
            if (output.trim().isEmpty()) {
                setG("SUSO_QX_RC", "1"); setG("SUSO_QX_MSG", "output path is blank"); return 0;
            }
            Path inputPath = resolvePath(file, cwd), outputPath = resolvePath(output, cwd);
            setG("SUSO_QX_RESOLVED", inputPath.toString());
            if (!Files.isRegularFile(inputPath)) {
                setG("SUSO_QX_RC", "1");
                setG("SUSO_QX_MSG", "questionnaire file not found after resolving against Stata's working directory: " + inputPath);
                return 0;
            }
            Path parent = outputPath.getParent();
            if (parent != null) Files.createDirectories(parent);
            Qx.writeCsv(inputPath, outputPath);
            setG("SUSO_QX_RC", "0"); setG("SUSO_QX_MSG", "");
        } catch (Throwable t) {
            setG("SUSO_QX_RC", "1");
            setG("SUSO_QX_MSG", t.getClass().getSimpleName() + ": " + safe(t.getMessage()));
        }
        return 0;
    }

    /** Exercise the exact SFI method descriptors used by the data loader inside Stata. */
    public static int sfiabi(String[] args) {
        try {
            int rc = Macro.setGlobal("SUSO_SFI_ABI", "macro-ok");
            if (rc != 0) return rc;
            rc = Data.addVarDouble("__suso_sfi_num");
            if (rc != 0) return rc;
            rc = Data.addVarStr("__suso_sfi_str", 20);
            if (rc != 0) return rc;
            rc = Data.addVarStrL("__suso_sfi_strl");
            if (rc != 0) return rc;
            int num = Data.getVarIndex("__suso_sfi_num"), str = Data.getVarIndex("__suso_sfi_str");
            int strl = Data.getVarIndex("__suso_sfi_strl");
            if (num <= 0 || str <= 0 || strl <= 0) return 111;
            rc = Data.setVarLabel(num, "SFI numeric probe");
            if (rc != 0) return rc;
            rc = Data.setObsTotal(1L);
            if (rc != 0) return rc;
            rc = Data.storeNum(num, 1L, 17.0);
            if (rc != 0) return rc;
            rc = Data.storeStr(str, 1L, "sfi-ok");
            if (rc != 0) return rc;
            rc = Data.storeStr(strl, 1L, "sfi-strl-ok");
            if (rc != 0) return rc;
            rc = Macro.setGlobal("SUSO_SFI_ABI", "ok");
            if (rc != 0) return rc;
            SFIToolkit.displayln("{txt}suso: Stata-Java SFI ABI probe passed.");
            return 0;
        } catch (Throwable t) {
            try { Macro.setGlobal("SUSO_SFI_ABI", "failed: " + t.getClass().getSimpleName()); }
            catch (Throwable ignored) { /* Preserve the original linkage failure. */ }
            SFIToolkit.displayln("{err}suso: SFI ABI probe failed: " + t);
            return 5100;
        }
    }


    private static final Pattern ISO_DT =
            Pattern.compile("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}(\\.\\d+)?(Z|[+-]\\d{2}:?\\d{2})?$");
    private static final long INT_SAFE = 1L << 53;

    private Stata() {}

    /** Print the running JVM version so users can confirm Java >= 11. Returns 0 (rc) for javacall. */
    public static int jvm(String[] args) {
        String v = System.getProperty("java.version", "?");
        String vendor = System.getProperty("java.vendor", "?");
        String home = System.getProperty("java.home", "?");
        SFIToolkit.displayln("{txt}  Java version : {res}" + v);
        SFIToolkit.displayln("{txt}  Java vendor  : {res}" + vendor);
        SFIToolkit.displayln("{txt}  Java home    : {res}" + home);
        Macro.setGlobal("SUSO_JAVAVER", v);
        Macro.setGlobal("SUSO_JARBUILD", BACKEND_BUILD);
        String loaded = "";
        try { loaded = new java.io.File(Stata.class.getProtectionDomain().getCodeSource().getLocation().toURI()).getPath(); }
        catch (Throwable unknown) { /* the front end reports an unknown location */ }
        Macro.setGlobal("SUSO_JARLOADED", loaded.replace('\\', '/'));
        Macro.setGlobal("SUSO_JARSAME", sameJar(loaded, g("SUSO_JAR")));
        Macro.setGlobal("SUSO_JAVAOK", isJava11Plus() ? "1" : "0");
        if (!isJava11Plus()) {
            SFIToolkit.displayln("{err}  WARNING: this package needs Java 11 or newer. The PATCH-based");
            SFIToolkit.displayln("{err}           operations (approve/reject/assign/archive/...) require it.");
        }
        return 0;
    }

    /** "1" when the classes come from the requested file or an identical copy, "0" when not, "" when unknown. */
    private static String sameJar(String loaded, String asked) {
        try {
            if (loaded.isEmpty() || asked.isEmpty()) return "";
            Path running = java.nio.file.Paths.get(loaded), requested = java.nio.file.Paths.get(asked);
            if (!Files.isRegularFile(running) || !Files.isRegularFile(requested)) return "";
            return Files.isSameFile(running, requested) || Files.size(running) == Files.size(requested)
                    && java.util.Arrays.equals(Files.readAllBytes(running), Files.readAllBytes(requested)) ? "1" : "0";
        } catch (Throwable unknown) {
            return "";
        }
    }

    /**
     * Prompt the user for credentials. Reads SUSO_PROMPT_USER (optional prefill) and writes
     * SUSO_USER / SUSO_PWD on success; sets SUSO_RC ("0" ok, "1" cancelled/unavailable) and
     * SUSO_MSG. Uses a masked Swing dialog in the GUI; falls back to the console in batch mode.
     */
    public static int prompt(String[] args) {
        try {
            String pre = g("SUSO_PROMPT_USER");
            boolean headless = java.awt.GraphicsEnvironment.isHeadless();
            if (!headless) {
                javax.swing.JTextField uf = new javax.swing.JTextField(pre, 22);
                javax.swing.JPasswordField pf = new javax.swing.JPasswordField(22);
                javax.swing.JPanel panel = new javax.swing.JPanel(new java.awt.GridLayout(0, 1, 4, 4));
                panel.add(new javax.swing.JLabel("Survey Solutions API user:"));
                panel.add(uf);
                panel.add(new javax.swing.JLabel("Password:"));
                panel.add(pf);
                // focus the empty field when shown
                pf.addAncestorListener(new javax.swing.event.AncestorListener() {
                    public void ancestorAdded(javax.swing.event.AncestorEvent e) {
                        (uf.getText().isEmpty() ? uf : pf).requestFocusInWindow();
                    }
                    public void ancestorMoved(javax.swing.event.AncestorEvent e) {}
                    public void ancestorRemoved(javax.swing.event.AncestorEvent e) {}
                });
                int ok = javax.swing.JOptionPane.showConfirmDialog(
                        null, panel, "suso \u2014 sign in",
                        javax.swing.JOptionPane.OK_CANCEL_OPTION,
                        javax.swing.JOptionPane.PLAIN_MESSAGE);
                if (ok != javax.swing.JOptionPane.OK_OPTION) {
                    setG("SUSO_RC", "1"); setG("SUSO_MSG", "sign-in cancelled"); return 0;
                }
                String u = uf.getText();
                String p = new String(pf.getPassword());
                if (u == null || u.trim().isEmpty()) {
                    setG("SUSO_RC", "1"); setG("SUSO_MSG", "no user name entered"); return 0;
                }
                setG("SUSO_USER", u.trim());
                setG("SUSO_PWD", p);
                setG("SUSO_RC", "0");
                return 0;
            }
            // headless: try the console (password is masked by the terminal)
            java.io.Console con = System.console();
            if (con != null) {
                String u = pre;
                if (u == null || u.isEmpty()) u = con.readLine("Survey Solutions API user: ");
                char[] p = con.readPassword("Password: ");
                if (u == null || u.trim().isEmpty()) {
                    setG("SUSO_RC", "1"); setG("SUSO_MSG", "no user name entered"); return 0;
                }
                setG("SUSO_USER", u.trim());
                setG("SUSO_PWD", p == null ? "" : new String(p));
                setG("SUSO_RC", "0");
                return 0;
            }
            setG("SUSO_RC", "1");
            setG("SUSO_MSG", "no interactive prompt available; set credentials with: suso config , user() password()");
        } catch (Throwable t) {
            setG("SUSO_RC", "1");
            setG("SUSO_MSG", "prompt failed: " + t.getClass().getSimpleName() + ": " + safe(t.getMessage()));
        }
        return 0;
    }

    /**
     * Extract a ZIP archive (including traditional ZipCrypto-encrypted exports). Reads
     * SUSO_ZIP_FILE, SUSO_ZIP_DIR (output folder) and SUSO_ZIP_PWD (optional password); writes
     * SUSO_RC, SUSO_MSG, SUSO_UNZIP_N (files written) and SUSO_UNZIP_DIR.
     */
    public static int unzip(String[] args) {
        try {
            String file = g("SUSO_ZIP_FILE");
            String dir  = g("SUSO_ZIP_DIR");
            String pwd  = g("SUSO_ZIP_PWD");
            setG("SUSO_UNZIP_N", "0"); setG("SUSO_UNZIP_DIR", "");
            setG("SUSO_UNZIP_MANIFEST", ""); setG("SUSO_UNZIP_BYTES", "0");
            setG("SUSO_UNZIP_BACKUP", "");
            if (file.isEmpty()) { setG("SUSO_RC", "198"); setG("SUSO_MSG", "no zip file specified"); return 0; }
            if (dir.isEmpty())  dir = new java.io.File(file).getParent();
            Zip.Result res = Zip.extract(file, dir, pwd);
            if (res.error != null) {
                setG("SUSO_RC", "679"); setG("SUSO_MSG", "unzip failed: " + res.error); return 0;
            }
            if (res.badPassword && res.files == 0) {
                setG("SUSO_RC", "459");
                setG("SUSO_MSG", "the archive is password-protected; supply the right password with unzipw(<pw>)");
                return 0;
            }
            setG("SUSO_UNZIP_N", Integer.toString(res.files));
            setG("SUSO_UNZIP_DIR", res.dir);
            setG("SUSO_UNZIP_MANIFEST", res.manifest);
            setG("SUSO_UNZIP_BYTES", Long.toString(res.bytes));
            setG("SUSO_UNZIP_BACKUP", res.backupDir);
            StringBuilder m = new StringBuilder();
            if (res.notice != null && !res.notice.isEmpty()) m.append(res.notice).append(" ");
            if (res.badPassword) m.append("warning: wrong/empty password on some entries; ");
            if (res.skipped > 0) m.append(res.skipped).append(" entr").append(res.skipped == 1 ? "y" : "ies")
                                  .append(" skipped (unsupported encryption/method); ");
            setG("SUSO_MSG", m.toString());
            setG("SUSO_RC", "0");
        } catch (Throwable t) {
            setG("SUSO_RC", "679");
            setG("SUSO_MSG", "unzip failed: " + t.getClass().getSimpleName() + ": " + safe(t.getMessage()));
        }
        return 0;
    }

    /**
     * GraphQL bridge. Posts to {@code <base>/graphql}. Two modes:
     * <ul>
     *   <li>JSON query/mutation: set SUSO_GQL_BODY to the full {@code {"query":...,"variables":...}} JSON.</li>
     *   <li>Multipart file upload (uploadMap): set SUSO_UP_FILE (+ optional SUSO_UP_NAME), SUSO_GQL_OPERATIONS
     *       (the operations JSON) and optionally SUSO_GQL_MAP (defaults to {@code {"0":["variables.file"]}}).</li>
     * </ul>
     * If SUSO_GQL_TODATA=="1", the array at SUSO_GQL_NODEPATH (dotted, e.g. "maps.nodes") under {@code data}
     * is loaded as the dataset. GraphQL {@code errors} are surfaced via SUSO_RC/SUSO_MSG even on HTTP 200.
     */
    public static int gql(String[] args) {
        try {
            String base = stripTrailingSlash(g("SUSO_BASE"));
            if (base.isEmpty()) { fail(910, "No server configured. Run:  suso config , server(<url>)"); return 0; }
            String authType = lo(g("SUSO_AUTHTYPE"), "basic");
            String authHeader;
            if ("bearer".equals(authType)) {
                String token = g("SUSO_TOKEN");
                if (token.isEmpty()) { fail(910, "Bearer auth selected but no token is set."); return 0; }
                authHeader = "Bearer " + token;
            } else {
                String user = g("SUSO_USER"), pwd = g("SUSO_PWD");
                if (user.isEmpty()) { fail(910, "No credentials configured."); return 0; }
                authHeader = "Basic " + Base64.getEncoder().encodeToString((user + ":" + pwd).getBytes(StandardCharsets.UTF_8));
            }
            int connTo = pInt(g("SUSO_CONNTO"), 30000), readTo = pInt(g("SUSO_READTO"), 300000);
            String proxyHost = g("SUSO_PROXYHOST"); int proxyPort = pInt(g("SUSO_PROXYPORT"), 0);
            String proxyUser = g("SUSO_PROXYUSER"), proxyPwd = g("SUSO_PROXYPWD");
            boolean insecure = "1".equals(g("SUSO_INSECURE"));
            boolean verbose  = "1".equals(g("SUSO_VERBOSE"));
            String url = base + "/graphql";
            // Stata 14 has no UTC clock; callers compare server times with this.
            setG("SUSO_UTCNOW", java.time.Instant.now().toString());

            for (String k : new String[]{"SUSO_RC","SUSO_HTTP","SUSO_MSG","SUSO_BODY",
                    "SUSO_NOBS","SUSO_NVARS","SUSO_TOTALCOUNT","SUSO_FKEYS"}) setG(k, "");

            String upFile = g("SUSO_UP_FILE");
            Http.Result res;
            if (!upFile.isEmpty()) {
                String ops  = g("SUSO_GQL_OPERATIONS").replace("__DOLLAR__", "$");
                String mapj = g("SUSO_GQL_MAP"); if (mapj.isEmpty()) mapj = "{\"0\":[\"variables.file\"]}";
                java.io.File f = new java.io.File(upFile);
                String fname = g("SUSO_UP_NAME"); if (fname.isEmpty()) fname = f.getName();
                if (!f.exists()) { fail(601, "map file not found: " + upFile); return 0; }
                byte[] fileBytes = java.nio.file.Files.readAllBytes(f.toPath());
                String CRLF = "\r\n";
                String boundary = "----susoBoundary" + Long.toHexString(System.nanoTime());
                java.io.ByteArrayOutputStream bo = new java.io.ByteArrayOutputStream();
                String pre = "--" + boundary + CRLF
                        + "Content-Disposition: form-data; name=\"operations\"" + CRLF + CRLF + ops + CRLF
                        + "--" + boundary + CRLF
                        + "Content-Disposition: form-data; name=\"map\"" + CRLF + CRLF + mapj + CRLF
                        + "--" + boundary + CRLF
                        + "Content-Disposition: form-data; name=\"0\"; filename=\"" + fname + "\"" + CRLF
                        + "Content-Type: application/zip" + CRLF + CRLF;
                bo.write(pre.getBytes(StandardCharsets.UTF_8));
                bo.write(fileBytes);
                bo.write((CRLF + "--" + boundary + "--" + CRLF).getBytes(StandardCharsets.UTF_8));
                if (verbose) SFIToolkit.displayln("{txt}[suso] POST " + url + "  (multipart upload "
                        + fileBytes.length + " bytes: " + fname + ")");
                res = Http.requestBytes("POST", url, authHeader, bo.toByteArray(),
                        "multipart/form-data; boundary=" + boundary, "application/json",
                        connTo, readTo, proxyHost, proxyPort, proxyUser, proxyPwd, insecure);
            } else {
                String body = g("SUSO_GQL_BODY").replace("__DOLLAR__", "$");
                if (verbose) {
                    SFIToolkit.displayln("{txt}[suso] POST " + url + "  (graphql)");
                    SFIToolkit.displayln("{txt}[suso] body: " + snippet(hideSecrets(body), 1200));
                }
                res = Http.request("POST", url, authHeader, body, "application/json", "application/json",
                        connTo, readTo, proxyHost, proxyPort, proxyUser, proxyPwd, insecure, "");
            }

            boolean change = !upFile.isEmpty() || isMutation(g("SUSO_GQL_BODY"));
            if (res.error != null) {
                setG("SUSO_HTTP", "0");
                fail(1, "Network/transport error: " + res.error + (change && res.unconfirmed ? UNCONFIRMED : ""));
                return 0;
            }
            int sc = res.status; setG("SUSO_HTTP", Integer.toString(sc));
            String rbody = res.body == null ? "" : res.body;
            setG("SUSO_BODY", snippet(rbody, 100000));

            Map<?, ?> root;
            try { root = parseGraphqlResponse(rbody); }
            catch (IllegalArgumentException malformed) {
                // Proxies and authentication layers may return HTML/plain text.
                // Preserve HTTP guidance while keeping strict success parsing.
                fail(sc >= 400 ? sc : 459,
                        sc >= 400 ? explain(sc, rbody, change) : malformed.getMessage());
                return 0;
            }
            Object errs = root.get("errors");
            if (errs instanceof List && !((List<?>) errs).isEmpty()) {
                fail(sc >= 400 ? sc : 1, "GraphQL error: " + firstGqlError((List<?>) errs));
                return 0;
            }
            if (sc < 200 || sc >= 300) { fail(sc, explain(sc, rbody, change)); return 0; }

            Object data = root.get("data");
            if (!(data instanceof Map)) {
                fail(459, "Invalid GraphQL response: expected a data object.");
                return 0;
            }
            if ("1".equals(g("SUSO_GQL_TODATA"))) {
                String nodePath = g("SUSO_GQL_NODEPATH");
                List<Object> arr;
                try { arr = graphqlRows(data, nodePath); }
                catch (IllegalArgumentException malformed) {
                    fail(459, malformed.getMessage());
                    return 0;
                }
                // totalCount as a sibling of the nodes array
                if (data instanceof Map && nodePath.contains(".")) {
                    Object pc = data;
                    for (String seg : nodePath.substring(0, nodePath.lastIndexOf('.')).split("\\."))
                        if (pc instanceof Map) pc = ((Map<?, ?>) pc).get(seg);
                    if (pc instanceof Map) putInt("SUSO_TOTALCOUNT", ((Map<?, ?>) pc).get("totalCount"));
                }
                buildDataset(arr);
                setG("SUSO_RC", "0"); setG("SUSO_MSG", "OK");
                return 0;
            }
            try { if (data != null) flattenScalars(Json.write(data)); } catch (Throwable ignore) {}
            setG("SUSO_RC", "0"); setG("SUSO_MSG", "OK");
        } catch (Throwable t) {
            fail(1, "gql failed: " + t.getClass().getSimpleName() + ": " + safe(t.getMessage()));
        }
        return 0;
    }

    /** Validate the response before any dataset-changing SFI calls. */
    static Map<?, ?> parseGraphqlResponse(String body) {
        Object root;
        try { root = Json.parse(body); }
        catch (RuntimeException malformed) {
            throw new IllegalArgumentException("Invalid GraphQL response: malformed JSON.", malformed);
        }
        if (!(root instanceof Map))
            throw new IllegalArgumentException("Invalid GraphQL response: expected a JSON object.");
        Map<?, ?> response = (Map<?, ?>) root;
        if (response.containsKey("errors") && !(response.get("errors") instanceof List))
            throw new IllegalArgumentException("Invalid GraphQL response: errors must be an array.");
        return response;
    }

    @SuppressWarnings("unchecked")
    static List<Object> graphqlRows(Object data, String nodePath) {
        Object current = data;
        if (!nodePath.isEmpty()) {
            for (String segment : nodePath.split("\\.", -1)) {
                if (!(current instanceof Map) || !((Map<?, ?>) current).containsKey(segment))
                    throw new IllegalArgumentException("Invalid GraphQL response: missing data." + nodePath + ".");
                current = ((Map<?, ?>) current).get(segment);
            }
        }
        if (!(current instanceof List))
            throw new IllegalArgumentException("Invalid GraphQL response: data." + nodePath + " must be an array.");
        for (Object row : (List<?>) current) {
            if (!(row instanceof Map))
                throw new IllegalArgumentException("Invalid GraphQL response: data." + nodePath + " contains a non-object row.");
        }
        return (List<Object>) current;
    }

    @SuppressWarnings("unchecked")
    private static String firstGqlError(List<?> errs) {
        Object e0 = errs.get(0);
        if (e0 instanceof Map) {
            Object m = ((Map<String, Object>) e0).get("message");
            if (m != null) return String.valueOf(m);
        }
        return String.valueOf(e0);
    }

    /**
     * Entry point invoked by {@code javacall}. The real outcome is conveyed to Stata through the
     * SUSO_* globals (notably SUSO_RC); the returned int is the javacall return code and is 0 unless
     * the bridge itself could not run.
     */
    public static int run(String[] args) {
        try {
            doRun();
        } catch (Throwable t) {
            setG("SUSO_RC", "1");
            if (g("SUSO_HTTP").isEmpty()) setG("SUSO_HTTP", "0");
            setG("SUSO_MSG", "Internal error: " + t.getClass().getSimpleName() + ": " + safe(t.getMessage()));
        }
        return 0;
    }

    private static void doRun() {
        // --- read inputs ---
        String base       = g("SUSO_BASE");
        String pathbase   = g("SUSO_PATHBASE");          // "" means server root
        String path       = g("SUSO_PATH");
        String method     = up(g("SUSO_METHOD"), "GET");
        String query      = g("SUSO_QUERY");
        String body       = g("SUSO_BODY_REQ");
        // The Stata layer encodes any '$' as __DOLLAR__ to avoid macro expansion of the
        // Survey Solutions "{guid}${version}" identity format. Translate it back here.
        if (query != null) query = query.replace("__DOLLAR__", "$");
        if (body != null) body = body.replace("__DOLLAR__", "$");
        String ctype      = g("SUSO_CTYPE");
        String accept     = g("SUSO_ACCEPT");
        String authType   = lo(g("SUSO_AUTHTYPE"), "basic");
        String user       = g("SUSO_USER");
        String pwd        = g("SUSO_PWD");
        String token      = g("SUSO_TOKEN");
        int connTo        = pInt(g("SUSO_CONNTO"), 30000);
        int readTo        = pInt(g("SUSO_READTO"), 300000);
        String proxyHost  = g("SUSO_PROXYHOST");
        int proxyPort     = pInt(g("SUSO_PROXYPORT"), 0);
        String proxyUser  = g("SUSO_PROXYUSER");
        String proxyPwd   = g("SUSO_PROXYPWD");
        boolean insecure  = "1".equals(g("SUSO_INSECURE"));
        String saveFile   = g("SUSO_SAVEFILE");
        boolean toData    = "1".equals(g("SUSO_TODATA"));
        String arrayKey   = g("SUSO_ARRAYKEY");
        boolean verbose   = "1".equals(g("SUSO_VERBOSE"));
        boolean destructive = "1".equals(g("SUSO_DESTRUCTIVE"));
        boolean allow       = "1".equals(g("SUSO_ALLOW_DESTRUCTIVE"));

        // Stata cannot safely carry a literal '$' (macro expansion). The .ado uses the token
        // __DOLLAR__ wherever a '$' is needed (e.g. questionnaire identity "guid$version").
        if (query != null) query = query.replace("__DOLLAR__", "$");
        if (body != null)  body  = body.replace("__DOLLAR__", "$");

        // --- reset outputs ---
        for (String k : new String[]{"SUSO_RC", "SUSO_HTTP", "SUSO_MSG", "SUSO_BODY",
                "SUSO_NOBS", "SUSO_NVARS", "SUSO_TOTALCOUNT", "SUSO_LIMIT", "SUSO_OFFSET",
                "SUSO_SAVED", "SUSO_BYTES", "SUSO_DATECOLS", "SUSO_FKEYS",
                "SUSO_SHA256", "SUSO_DOWNLOAD_SECONDS", "SUSO_ATTEMPTS", "SUSO_BACKUP"}) setG(k, "");

        if (base == null || base.isEmpty()) {
            fail(910, "No server configured. Run:  suso config , server(<url>) workspace(<name>)");
            return;
        }

        // --- safety backstop: never run a destructive verb without the explicit flag ---
        if (destructive && !allow) {
            setG("SUSO_HTTP", "0");
            fail(909, "Destructive operation blocked by the Java safety backstop "
                    + "(SUSO_ALLOW_DESTRUCTIVE was not set). No request was sent.");
            return;
        }

        // --- a damaged JSON body is stopped here, before anything reaches the server ---
        if (body != null && !body.isEmpty()
                && (ctype == null || ctype.isEmpty() || ctype.toLowerCase(Locale.ROOT).contains("json"))) {
            try { Json.parse(body); }
            catch (RuntimeException malformed) {
                setG("SUSO_HTTP", "0");
                fail(911, "The request body is not valid JSON (" + safe(malformed.getMessage())
                        + "). No request was sent. In Stata text, an apostrophe right after a double quote ends the "
                        + "quoted option: write it as \\u0027 inside JSON.");
                return;
            }
        }

        // --- auth header ---
        String authHeader;
        if ("bearer".equals(authType)) {
            if (token == null || token.isEmpty()) { fail(910, "Bearer auth selected but no token is set."); return; }
            authHeader = "Bearer " + token;
        } else {
            if (user == null || user.isEmpty()) {
                fail(910, "No credentials configured. Run:  suso config , user(<api user>) password(<pw>)");
                return;
            }
            String creds = user + ":" + (pwd == null ? "" : pwd);
            authHeader = "Basic " + Base64.getEncoder().encodeToString(creds.getBytes(StandardCharsets.UTF_8));
        }

        // --- URL ---
        String b = stripTrailingSlash(base);
        String prefix = (pathbase == null) ? "" : pathbase;
        if (!prefix.isEmpty() && !prefix.startsWith("/")) prefix = "/" + prefix;
        prefix = stripTrailingSlash(prefix);
        String p = (path == null) ? "" : path;
        if (!p.isEmpty() && !p.startsWith("/")) p = "/" + p;
        String url = b + prefix + p;
        if (query != null && !query.isEmpty()) url = url + (url.contains("?") ? "&" : "?") + query;

        if (verbose) {
            SFIToolkit.displayln("{txt}[suso] " + method + " " + url
                    + (insecure ? "  {err}(TLS verification DISABLED)" : ""));
        }

        // --- execute ---
        Http.Result res = Http.request(method, url, authHeader, body, ctype, accept,
                connTo, readTo, proxyHost, proxyPort, proxyUser, proxyPwd, insecure, saveFile);

        if (res.error != null) {
            setG("SUSO_HTTP", "0");
            // The hint would send the user to the network for a wrong address or a folder without write permission.
            fail(1, (res.localFile ? "Local file error: " : "Network/transport error: ") + res.error
                    + (res.unconfirmed && !"GET".equals(method) ? UNCONFIRMED
                    : insecure || res.localFile || res.error.startsWith("TransferException") ? "" : "  (TLS/proxy issue on the WBG network? See 'suso doctor' and the SSL notes in the README.)"));
            return;
        }

        int sc = res.status;
        setG("SUSO_HTTP", Integer.toString(sc));

        if (sc >= 200 && sc < 300) {
            if (saveFile != null && !saveFile.isEmpty()) {
                setG("SUSO_SAVED", res.savedPath == null ? "" : res.savedPath);
                setG("SUSO_BYTES", Long.toString(res.bytes));
                setG("SUSO_SHA256", res.sha256);
                setG("SUSO_DOWNLOAD_SECONDS", Double.toString(res.elapsedSeconds));
                setG("SUSO_ATTEMPTS", Integer.toString(res.attempts));
                setG("SUSO_BACKUP", res.backupPath);
                setG("SUSO_MSG", "Saved " + res.bytes + " bytes to " + res.savedPath);
                setG("SUSO_RC", "0");
                return;
            }
            if (res.body != null && res.body.stripLeading().startsWith("<")) {
                // A proxy or sign-in page also answers 200. It is never an API reply.
                setG("SUSO_BODY", snippet(res.body, 4000));
                fail(459, "The reply (HTTP " + sc + ") is a web page, not Survey Solutions API data, so the request "
                        + "was probably not carried out. Check server() and workspace(), and any proxy or sign-in page.");
                return;
            }
            if (toData) {
                try {
                    loadToData(res.body, arrayKey);
                    setG("SUSO_RC", "0");
                    setG("SUSO_MSG", "OK");
                } catch (Throwable t) {
                    setG("SUSO_BODY", snippet(res.body, 4000));
                    fail(2, "Response received but could not be parsed into a dataset: " + safe(t.getMessage()));
                }
                return;
            }
            setG("SUSO_BODY", snippet(res.body, 100000));
            // Half a reply, or a proxy's text, would otherwise be shown as an object with empty fields.
            if ("GET".equals(method) && unreadable(res, p)) {
                fail(459, "The reply (HTTP " + sc + ") cannot be read: it is incomplete, or not Survey Solutions data. "
                        + "Try again; if it stays, check server() and any proxy.");
                return;
            }
            try { flattenScalars(res.body); } catch (Throwable ignore) { /* best effort */ }
            setG("SUSO_RC", "0");
            setG("SUSO_MSG", "OK");
            return;
        }

        // --- error statuses ---
        setG("SUSO_BODY", snippet(res.body, 20000));
        fail(sc, explain(sc, res.body, !"GET".equals(method)));
    }

    private static final String UNCONFIRMED = ". It is not known whether the server carried out this request: "
            + "look on the server before you send it again.";

    /** A proxy answers 502 or 504 when the server behind it was too slow; that server may still finish the change. */
    private static String explain(int sc, String body, boolean change) {
        String text = friendly(sc, body);
        return change && (sc == 502 || sc == 504) ? text.replaceAll("[.\\s]+$", "") + UNCONFIRMED : text;
    }

    private static boolean unreadable(Http.Result res, String path) {
        String type = res.contentType == null ? "" : res.contentType.toLowerCase(Locale.ROOT);
        if (res.body == null || res.body.trim().isEmpty()) return false;
        if (!type.contains("json") && !(path.startsWith("/api/") && (type.isEmpty() || type.startsWith("text/plain")))) return false;
        try { Json.parse(res.body); return false; }
        catch (RuntimeException malformed) { return true; }
    }

    /** The request text for verbose, without passwords: logs are often shared. */
    static String hideSecrets(String body) {
        if (!Pattern.compile("(?i)passw|pwd|token|secret|credential").matcher(body).find()) return body;
        try {
            Map<?, ?> root = (Map<?, ?>) Json.parse(body);
            LinkedHashMap<String, Object> shown = new LinkedHashMap<>(), values = new LinkedHashMap<>();
            shown.put("query", hideQuoted(String.valueOf(root.get("query"))));
            // A password can be in a variable of any name.
            if (root.get("variables") instanceof Map)
                for (Object name : ((Map<?, ?>) root.get("variables")).keySet()) values.put(String.valueOf(name), "***");
            shown.put("variables", values);
            return Json.write(shown);
        } catch (RuntimeException malformed) { return "(not shown: it may hold a password)"; }
    }

    /** The query with every quoted text replaced; a loop, because a pattern overflows on long texts. */
    private static String hideQuoted(String query) {
        StringBuilder out = new StringBuilder();
        boolean quoted = false;
        for (int i = 0; i < query.length(); i++) {
            char ch = query.charAt(i);
            if (quoted && ch == '\\') { i++; continue; }
            if (ch == '"') { quoted = !quoted; out.append(quoted ? "\"***" : "\""); }
            else if (!quoted) out.append(ch);
        }
        return out.toString();
    }

    private static boolean isMutation(String body) {
        try {
            String query = String.valueOf(((Map<?, ?>) Json.parse(body)).get("query"));
            return Pattern.compile("(?m)^\\s*mutation\\b").matcher(query.replaceAll("#.*", "")).find();
        } catch (RuntimeException malformed) { return false; }
    }

    // ----------------------------------------------------------- data loading

    private static void loadToData(String body, String preferredKey) {
        Object root = Json.parse(body);

        if (root instanceof Map) {
            Map<?, ?> m = (Map<?, ?>) root;
            putInt("SUSO_TOTALCOUNT", m.get("TotalCount"));
            putInt("SUSO_LIMIT", m.get("Limit"));
            putInt("SUSO_OFFSET", m.get("Offset"));
            if (m.containsKey("recordsTotal")) putInt("SUSO_TOTALCOUNT", m.get("recordsTotal"));
        }

        List<Object> arr = locateArray(root, preferredKey);
        buildDataset(arr);
        labelFromHeaders(root, arr);
    }

    /** The statistics report sends readable column titles apart from the rows, in column order. */
    private static void labelFromHeaders(Object root, List<Object> arr) {
        if (!(root instanceof Map) || arr.isEmpty() || !(arr.get(0) instanceof Map)) return;
        Object titles = ((Map<?, ?>) root).get("headers");
        if (!(titles instanceof List) || ((List<?>) titles).size() != Data.getVarCount()
                || ((Map<?, ?>) arr.get(0)).size() != Data.getVarCount()) return;
        int vi = 0;
        for (Object title : (List<?>) titles) {
            vi++;
            if (!(title instanceof String) || ((String) title).trim().isEmpty()) continue;
            String text = ((String) title).trim();
            if (text.codePointCount(0, text.length()) > 80) text = text.substring(0, text.offsetByCodePoints(0, 80));
            SfiCheck.ok(Data.setVarLabel(vi, text));
        }
    }

    @SuppressWarnings("unchecked")
    private static List<Object> locateArray(Object root, String preferredKey) {
        if (root == null) return new ArrayList<>();          // 204, empty body or null: no rows
        if (root instanceof List) return (List<Object>) root;
        if (root instanceof Map) {
            Map<String, Object> m = (Map<String, Object>) root;
            if (m.isEmpty()) return new ArrayList<>();           // an object without fields holds no row
            if (preferredKey != null && !preferredKey.isEmpty()
                    && m.containsKey(preferredKey) && m.get(preferredKey) == null) return new ArrayList<>();
            if (preferredKey != null && !preferredKey.isEmpty()
                    && m.get(preferredKey) instanceof List) {
                return (List<Object>) m.get(preferredKey);
            }
            String[] common = {"Interviews", "Assignments", "Users", "Questionnaires",
                    "History", "Records", "Answers", "data", "Data", "Items"};
            for (String k : common) {
                if (m.get(k) instanceof List) { noteOtherList(preferredKey, k); return (List<Object>) m.get(k); }
            }
            for (Map.Entry<String, Object> e : m.entrySet()) {
                if (e.getValue() instanceof List) {
                    noteOtherList(preferredKey, e.getKey());
                    return (List<Object>) e.getValue();
                }
            }
            // A list reply whose list is null has no rows.
            for (String k : common) if (m.containsKey("TotalCount") && m.containsKey(k) && m.get(k) == null) return new ArrayList<>();
            noteOtherList(preferredKey, "");
            // single object -> one-row dataset
            List<Object> one = new ArrayList<>();
            one.add(root);
            return one;
        }
        // scalar -> single cell
        List<Object> one = new ArrayList<>();
        one.add(root);
        return one;
    }

    /** Say so when the requested list is not in the reply and something else is loaded. */
    private static void noteOtherList(String asked, String used) {
        if (asked == null || asked.isEmpty()) return;
        SFIToolkit.displayln("{txt}suso: note - the reply has no list called " + clean(asked) + "; "
                + (used.isEmpty() ? "its fields were loaded as one row." : "the list " + clean(used) + " was loaded."));
    }

    private static String clean(String name) {
        return snippet(name, 60).replaceAll("[{}\\p{Cntrl}]", " ");
    }

    private static void buildDataset(List<Object> arr) {
        int n = arr.size();
        if (n == 0) {
            setG("SUSO_NOBS", "0");
            setG("SUSO_NVARS", "0");
            return;
        }

        // 1) collect column order + per-column type info
        LinkedHashMap<String, Col> cols = new LinkedHashMap<>();
        for (Object o : arr) {
            if (o instanceof Map) {
                for (Map.Entry<?, ?> e : ((Map<?, ?>) o).entrySet()) {
                    String key = String.valueOf(e.getKey());
                    cols.computeIfAbsent(key, k -> new Col()).observe(e.getValue());
                }
            } else {
                cols.computeIfAbsent("value", k -> new Col()).observe(o);
            }
        }

        // 2) sanitize variable names (deduped)
        List<String> keys = new ArrayList<>(cols.keySet());
        Set<String> used = new HashSet<>();
        LinkedHashMap<String, String> varName = new LinkedHashMap<>();
        for (String key : keys) varName.put(key, uniqueName(variableName(key), used));

        // 3) create variables
        LinkedHashMap<String, Integer> idx = new LinkedHashMap<>();
        StringBuilder dateCols = new StringBuilder();
        for (String key : keys) {
            Col c = cols.get(key);
            String vn = varName.get(key);
            if (c.isString()) {
                int len = Math.max(1, c.maxLen);
                if (len > 2045) SfiCheck.ok(Data.addVarStrL(vn));
                else SfiCheck.ok(Data.addVarStr(vn, len));
            } else {
                SfiCheck.ok(Data.addVarDouble(vn));
            }
            int vi = Data.getVarIndex(vn);
            if (vi <= 0) throw new RuntimeException("Could not create variable '" + vn + "'");
            idx.put(key, vi);
            SfiCheck.ok(Data.setVarLabel(vi, key));
            if (c.isDate()) {
                if (dateCols.length() > 0) dateCols.append(" ");
                dateCols.append(vn);
            }
        }

        // 4) set observations and store values.
        //    New Stata cells default to missing (numeric) / "" (string), so null cells are
        //    simply left untouched -- this also avoids a dependency on Data.getMissingValue().
        SfiCheck.ok(Data.setObsTotal(n));
        for (int row = 0; row < n; row++) {
            long obs = row + 1;
            Object o = arr.get(row);
            if (o instanceof Map) {
                Map<?, ?> m = (Map<?, ?>) o;
                for (String key : keys) store(idx.get(key), obs, m.get(key), cols.get(key));
            } else {
                store(idx.get("value"), obs, o, cols.get("value"));
            }
        }

        setG("SUSO_NOBS", Integer.toString(n));
        setG("SUSO_NVARS", Integer.toString(keys.size()));
        setG("SUSO_DATECOLS", dateCols.toString());
    }

    private static void store(int vi, long obs, Object val, Col c) {
        if (val == null) return; // leave default (missing / "")
        if (c.isString()) {
            String s;
            if (val instanceof String) s = (String) val;
            else if (val instanceof Boolean) s = ((Boolean) val) ? "true" : "false";
            else if (val instanceof Map || val instanceof List) s = Json.write(val);
            else s = String.valueOf(val);
            if (!c.strL && c.maxLen > 0 && s.length() > c.maxLen) s = s.substring(0, c.maxLen);
            SfiCheck.ok(Data.storeStr(vi, obs, s));
        } else {
            double d;
            if (val instanceof Boolean) d = ((Boolean) val) ? 1.0 : 0.0;
            else if (val instanceof Number) d = ((Number) val).doubleValue();
            else return; // unexpected for a numeric column; leave missing
            if (!(Math.abs(d) < 8.98e307)) return; // outside Stata's double range: missing
            SfiCheck.ok(Data.storeNum(vi, obs, d));
        }
    }

    /** Column type accumulator. */
    private static final class Col {
        boolean anyString, anyBool, anyNum, anyFrac, anyComplex, anyBigInt, anyNonNull, anyStringValue;
        boolean allDateLike = true;
        int maxLen = 0;
        boolean strL = false;

        void observe(Object v) {
            if (v == null) return;
            anyNonNull = true;
            if (v instanceof String) {
                anyString = true; anyStringValue = true;
                String s = (String) v;
                if (s.getBytes(StandardCharsets.UTF_8).length > maxLen) maxLen = s.getBytes(StandardCharsets.UTF_8).length;
                if (!ISO_DT.matcher(s).matches()) allDateLike = false;
            } else if (v instanceof Boolean) {
                anyBool = true; allDateLike = false;
                if (maxLen < 5) maxLen = 5;
            } else if (v instanceof Long) {
                anyNum = true; allDateLike = false;
                long l = (Long) v;
                if (Math.abs(l) > INT_SAFE) anyBigInt = true;
                int len = Long.toString(l).getBytes(StandardCharsets.UTF_8).length;
                if (len > maxLen) maxLen = len;
            } else if (v instanceof java.math.BigInteger) {
                anyNum = true; anyBigInt = true; allDateLike = false;
                maxLen = Math.max(maxLen, v.toString().length());
            } else if (v instanceof Double) {
                anyNum = true; anyFrac = true; allDateLike = false;
                int len = Double.toString((Double) v).getBytes(StandardCharsets.UTF_8).length;
                if (len > maxLen) maxLen = len;
            } else {
                anyComplex = true; allDateLike = false;
                String s = Json.write(v);
                if (s.getBytes(StandardCharsets.UTF_8).length > maxLen) maxLen = s.getBytes(StandardCharsets.UTF_8).length;
            }
            strL = maxLen > 2045;
        }

        /** Treat as a string column if it has text, complex values, or integers too big for exact doubles. */
        boolean isString() { return anyString || anyComplex || anyBigInt; }

        /** A pure ISO-datetime string column. */
        boolean isDate() {
            return anyStringValue && allDateLike && !anyComplex && !anyBool && !anyNum;
        }
    }

    // ------------------------------------------------------- scalar flattening

    private static void flattenScalars(String body) {
        Object root = Json.parse(body);
        if (!(root instanceof Map)) return;
        Map<?, ?> m = (Map<?, ?>) root;
        List<String> keys = new ArrayList<>();
        Set<String> used = new HashSet<>();
        for (Map.Entry<?, ?> e : m.entrySet()) {
            String key = String.valueOf(e.getKey());
            Object v = e.getValue();
            String sval;
            if (v == null) sval = "";
            else if (v instanceof String) sval = (String) v;
            else if (v instanceof Boolean) sval = ((Boolean) v) ? "1" : "0";
            else if (v instanceof Number) sval = numStr(v);
            else sval = Json.write(v);
            String k = uniqueName(sanitizeName(key, 28).toLowerCase(Locale.ROOT), used);
            keys.add(k);
            // Numbered, because SUSO_F_<field> can exceed Stata's 32-character limit.
            setG("SUSO_F_" + keys.size(), snippet(sval, 8000));
            // Right after an update, Stata can still hold the programs of 1.7.43, which read the field by its name.
            if (k.length() <= 25) setG("SUSO_F_" + k, snippet(sval, 8000));
        }
        setG("SUSO_FKEYS", String.join(" ", keys));
    }

    // ----------------------------------------------------------- status text

    private static String friendly(int sc, String body) {
        // A web page from the server or a proxy, or an empty object, explains nothing in a one-line message.
        String reason = validationMessage(body);
        String text = stripJsonNoise(reason.isEmpty() ? body : reason);
        String shortBody = text.startsWith("<") || text.equals("{}") || text.equals("[]") ? "" : snippet(text, 400);
        switch (sc) {
            case 400: {
                String v = validationMessage(body);
                return "Bad request (400)." + (v.isEmpty() ? (shortBody.isEmpty() ? "" : " " + shortBody) : " " + v);
            }
            case 401:
                return "Unauthorized (401). Check the API user name/password, that the account has an API-capable "
                        + "role, and that it is assigned to this workspace.";
            case 403:
                return "Forbidden (403). The authenticated user lacks permission for this operation or workspace."
                        + (shortBody.isEmpty() ? "" : "  Server: " + shortBody);
            case 404:
                return "Not found (404). Check the id / name and the workspace."
                        + (shortBody.isEmpty() ? "" : "  Server: " + shortBody);
            case 406:
                return "Not acceptable (406). The target is in a state that does not allow this operation "
                        + "(e.g. the interview status, or the assignment cannot be changed)."
                        + (shortBody.isEmpty() ? "" : "  Server: " + shortBody);
            case 409:
                return "Conflict (409)." + (shortBody.isEmpty() ? "" : " " + shortBody);
            case 429:
                return "Rate limited (429). Slow down and retry.";
            default:
                if (sc >= 500) return "Server error (" + sc + ")." + (shortBody.isEmpty() ? "" : " " + shortBody);
                return "HTTP " + sc + "." + (shortBody.isEmpty() ? "" : " " + shortBody);
        }
    }

    @SuppressWarnings("unchecked")
    private static String validationMessage(String body) {
        try {
            Object root = Json.parse(body);
            if (!(root instanceof Map)) return "";
            // Field names arrive as Errors or errors depending on the server version.
            Map<String, Object> m = new java.util.TreeMap<>(String.CASE_INSENSITIVE_ORDER);
            m.putAll((Map<String, Object>) root);
            StringBuilder sb = new StringBuilder();
            Object errs = m.get("Errors");
            if (errs == null && m.get("VerificationStatus") instanceof Map) {
                Map<String, Object> vs = new java.util.TreeMap<>(String.CASE_INSENSITIVE_ORDER);
                vs.putAll((Map<String, Object>) m.get("VerificationStatus"));
                errs = vs.get("Errors");
            }
            if (errs instanceof List) {
                for (Object v : (List<?>) errs) {
                    Object text = v;
                    if (v instanceof Map) {
                        Map<String, Object> one = new java.util.TreeMap<>(String.CASE_INSENSITIVE_ORDER);
                        one.putAll((Map<String, Object>) v);
                        text = one.get("Message") != null ? one.get("Message") : Json.write(v);
                    }
                    appendMsg(sb, String.valueOf(text));
                }
            }
            if (errs instanceof Map) {
                for (Map.Entry<?, ?> e : ((Map<?, ?>) errs).entrySet()) {
                    Object vals = e.getValue();
                    if (vals instanceof List) {
                        for (Object v : (List<?>) vals) appendMsg(sb, String.valueOf(v));
                    } else {
                        appendMsg(sb, String.valueOf(vals));
                    }
                }
            }
            if (sb.length() == 0) {
                if (m.get("Message") != null) appendMsg(sb, String.valueOf(m.get("Message")));
                else if (m.get("Detail") != null) appendMsg(sb, String.valueOf(m.get("Detail")));
                else if (m.get("Title") != null) appendMsg(sb, String.valueOf(m.get("Title")));
            }
            return sb.toString();
        } catch (Throwable t) {
            return "";
        }
    }

    private static void appendMsg(StringBuilder sb, String s) {
        if (s == null || s.isEmpty() || "null".equals(s)) return;
        if (sb.length() > 0) sb.append("  ");
        sb.append(s);
    }

    // --------------------------------------------------------------- helpers

    private static String g(String name) {
        String v = Macro.getGlobal(name);
        return v == null ? "" : v;
    }

    private static void setG(String name, String value) {
        Macro.setGlobal(name, value == null ? "" : value);
    }

    private static void fail(int code, String msg) {
        setG("SUSO_RC", Integer.toString(code));
        setG("SUSO_MSG", msg);
    }

    private static void putInt(String name, Object v) {
        if (v instanceof Number) setG(name, Long.toString(((Number) v).longValue()));
    }

    private static String numStr(Object v) {
        if (v instanceof Long) return Long.toString((Long) v);
        if (v instanceof Double) {
            double d = (Double) v;
            if (d == Math.floor(d) && !Double.isInfinite(d) && Math.abs(d) < 1e15)
                return Long.toString((long) d);
            return Double.toString(d);
        }
        return String.valueOf(v);
    }

    private static String sanitizeName(String key, int maxLen) {
        if (key == null || key.isEmpty()) return "v";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < key.length() && sb.length() < maxLen; i++) {
            char c = key.charAt(i);
            if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_')
                sb.append(c);
            else
                sb.append('_');
        }
        if (sb.length() == 0) return "v";
        char f = sb.charAt(0);
        if (!((f >= 'A' && f <= 'Z') || (f >= 'a' && f <= 'z') || f == '_')) sb.insert(0, '_');
        if (sb.length() > maxLen) sb.setLength(maxLen);
        return sb.toString();
    }

    /** Stata refuses its reserved words as variable names; keep the word readable. */
    private static String variableName(String key) {
        String name = sanitizeName(key, 32);
        return name.matches("_all|_b|byte|_coef|_cons|double|float|if|in|int|long|_n|_N|_pi|_pred|_rc|_se|_skip"
                + "|str[0-9]+|strL|using|with") ? name + "_" : name;
    }

    private static String uniqueName(String base, Set<String> used) {
        String name = base;
        int k = 1;
        while (used.contains(name.toLowerCase(Locale.ROOT))) {
            String suffix = Integer.toString(++k);
            int cut = Math.min(base.length(), 32 - suffix.length());
            name = base.substring(0, Math.max(1, cut)) + suffix;
        }
        used.add(name.toLowerCase(Locale.ROOT));
        return name;
    }

    private static String snippet(String s, int max) {
        if (s == null) return "";
        if (s.length() <= max) return s;
        return s.substring(0, max) + " ...[truncated " + (s.length() - max) + " chars]";
    }

    private static String stripJsonNoise(String s) {
        if (s == null) return "";
        return s.replace("\r", " ").replace("\n", " ").trim();
    }

    private static String up(String s, String dflt) { return (s == null || s.isEmpty()) ? dflt : s.toUpperCase(Locale.ROOT); }
    private static String lo(String s, String dflt) { return (s == null || s.isEmpty()) ? dflt : s.toLowerCase(Locale.ROOT); }
    private static String safe(String s) { return s == null ? "" : s; }
    private static String stripTrailingSlash(String s) {
        if (s == null) return "";
        while (s.endsWith("/")) s = s.substring(0, s.length() - 1);
        return s;
    }

    private static int pInt(String s, int dflt) {
        if (s == null || s.isEmpty()) return dflt;
        try { return Integer.parseInt(s.trim()); } catch (NumberFormatException e) { return dflt; }
    }

    private static boolean isJava11Plus() {
        String v = System.getProperty("java.specification.version", "1.8");
        try {
            if (v.startsWith("1.")) return false;            // 1.8 etc.
            return Integer.parseInt(v.split("\\.")[0]) >= 11;
        } catch (Exception e) {
            return false;
        }
    }
}
