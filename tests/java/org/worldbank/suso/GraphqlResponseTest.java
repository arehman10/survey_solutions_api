package org.worldbank.suso;

import java.util.List;
import java.util.Map;

/** Reject malformed GraphQL responses before SFI can clear the active dataset. */
public final class GraphqlResponseTest {
    private static int checks;

    public static void main(String[] args) {
        for (String invalid : new String[]{"{not json", "", "null", "[]", "1", "true", "\"text\"",
                "{\"errors\":null}", "{\"errors\":\"failure\"}", "{\"errors\":{}}"}) {
            reject(() -> Stata.parseGraphqlResponse(invalid), "invalid response accepted: " + invalid);
        }
        Map<?, ?> response = Stata.parseGraphqlResponse("{\"data\":{\"maps\":{\"nodes\":[{\"name\":\"qa\"}],\"totalCount\":1}}}");
        List<Object> rows = Stata.graphqlRows(response.get("data"), "maps.nodes");
        check(rows.size() == 1 && "qa".equals(((Map<?, ?>) rows.get(0)).get("name")), "valid nodes changed");
        response = Stata.parseGraphqlResponse("{\"data\":{\"maps\":{\"nodes\":[]}}}");
        check(Stata.graphqlRows(response.get("data"), "maps.nodes").isEmpty(), "valid empty list rejected");
        response = Stata.parseGraphqlResponse("{\"errors\":[{\"message\":\"rejected\"}],\"data\":null}");
        check(((List<?>) response.get("errors")).size() == 1, "GraphQL error envelope rejected");
        for (String invalid : new String[]{"null", "{}", "[]", "{\"maps\":null}",
                "{\"maps\":[]}", "{\"maps\":{}}", "{\"maps\":{\"nodes\":null}}",
                "{\"maps\":{\"nodes\":{}}}", "{\"maps\":{\"nodes\":[null]}}",
                "{\"maps\":{\"nodes\":[1]}}", "{\"maps\":{\"nodes\":[[]]}}"}) {
            reject(() -> Stata.graphqlRows(Json.parse(invalid), "maps.nodes"), "invalid nodes accepted: " + invalid);
        }
        System.out.println("PASS GraphqlResponseTest: " + checks + " assertions");
    }

    private static void reject(Runnable operation, String message) {
        checks++;
        try { operation.run(); }
        catch (IllegalArgumentException expected) { return; }
        throw new AssertionError(message);
    }

    private static void check(boolean condition, String message) {
        checks++;
        if (!condition) throw new AssertionError(message);
    }
}
