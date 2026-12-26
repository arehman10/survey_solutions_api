/*
 * Recovered from the shipped SuSo backend (CFR 0.152), then restored to compilable source.
 * The questionnaire expression grammar is retained for compatibility.
 */
package org.worldbank.suso;

import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

final class Qx {
    static final char PAIR_SEP = '\u001d';
    static final char KV_SEP = '\u001e';
    static final String[] HEADER = new String[]{"qx_var", "qx_section", "qx_subsection", "qx_type", "qx_text", "qx_section_enable", "qx_group_enable", "qx_item_enable", "qx_parent_enable", "qx_enable", "qx_enable_deps", "qx_calc", "qx_nval", "qx_valmsg", "qx_opts", "qx_optvals", "qx_optmap", "qx_nopts", "qx_section_tri", "qx_group_tri", "qx_item_tri"};
    private static final Pattern QUESTION_START = Pattern.compile("<div\\s+class=\\\"question-container\\\"[^>]*>", 2);
    private static final Pattern DIV_TOKEN = Pattern.compile("<div\\b[^>]*>|</div>", 2);
    private static final Pattern VAR = Pattern.compile("class=\\\"variable_name\\\">\\s*(.*?)\\s*</div>", 34);
    private static final Pattern TITLE = Pattern.compile("class=\\\"question-title\\\"[^>]*>(.*?)</div>", 34);
    private static final Pattern TYPE = Pattern.compile("class=\\\"type\\\">\\s*(.*?)\\s*</div>", 34);
    private static final Pattern CONDITION = Pattern.compile("class=\\\"condition\\\">\\s*<span>E</span>(.*?)</div>", 34);
    private static final Pattern CALC = Pattern.compile("class=\\\"variable-expression\\\">(.*?)</div>", 34);
    private static final Pattern VALIDATION = Pattern.compile("class=\\\"validation-expression\\\"", 2);
    private static final Pattern VALIDATION_MSG = Pattern.compile("class=\\\"validation-message\\\"><span>M[0-9]+</span>(.*?)</div>", 34);
    private static final Pattern OPTION = Pattern.compile("class=\\\"option-value\\\"><span\\s*>(.*?)</span>.*?<label[^>]*>(.*?)</label>", 34);
    private static final Pattern SECTION_NAME = Pattern.compile("<h2[^>]*>(.*?)</h2>", 34);
    private static final Pattern GROUP_NAME = Pattern.compile("class=\\\"sub_section\\\"[^>]*>(.*?)</div>", 34);
    private static final Pattern APPENDIX = Pattern.compile("<span\\s+class=\\\"number\\\">\\[([0-9]+)]</span>\\s*<div\\s+class=\\\"appendix_detail\\\">(.*?)</div>", 34);
    private static final Pattern APPENDIX_ID = Pattern.compile("<a\\b[^>]*\\bid=\\\"((?:condition|variables)-[^\\\"]+)\\\"[^>]*>.*?</a>(.*)", 34);
    private static final Pattern APPENDIX_PRE = Pattern.compile("<pre[^>]*>(.*?)</pre>", 34);
    /** Long code is cut in the preview; this link names the appendix entry with the full text. */
    private static final Pattern MORE = Pattern.compile("<div\\s+class=\\\"more\\\"[^>]*>(?:\\s*<a\\s+href=\\\"#([^\\\"]+)\\\")?", 34);
    /** Marks code that is still incomplete; it is not valid in a condition. */
    private static final char CUT = '\u2026';
    private static final Pattern HTML_TAG = Pattern.compile("<[^>]*>", 32);
    private static final Pattern ENTITY_NUM = Pattern.compile("&#(x[0-9A-Fa-f]+|[0-9]+);");
    /** A quoted string (kept) or a line/block comment (group 1, dropped). */
    private static final Pattern COMMENT = Pattern.compile("\"[^\"\\\\]*+(?:\\\\.[^\"\\\\]*+)*+\"|(//[^\\n\\r]*+|/\\*.*?\\*/)", Pattern.DOTALL);
    private static final Pattern BREAK = Pattern.compile("<br\\s*/?>", Pattern.CASE_INSENSITIVE);
    /** The preview writes a group or roster as its own header div, then its children, then a footer div. */
    private static final Pattern GROUP_TOKEN = Pattern.compile("<section class=\"section\"|<div class=\"(?:group|roster|group_footer)\">");
    private static final String ID = "([A-Za-z_][A-Za-z0-9_]*)";
    private static final Pattern IDENT = Pattern.compile("[A-Za-z_][A-Za-z0-9_]*");
    private static final Pattern QUOTED = Pattern.compile("\"[^\"\\\\]*+(?:\\\\.[^\"\\\\]*+)*+\"", Pattern.DOTALL);

    private Qx() {
    }

    static List<Map<String, String>> parse(Path path) throws IOException {
        String string;
        String string2 = Files.readString(path, StandardCharsets.UTF_8).replace("\r", "");
        Map<String, String> map = Qx.parseAppendix(string2);
        ArrayList<int[]> arrayList = new ArrayList<>();
        Matcher matcher = QUESTION_START.matcher(string2);
        while (matcher.find()) {
            arrayList.add(new int[]{matcher.start(), matcher.end()});
        }
        ArrayList<Map<String, String>> arrayList2 = new ArrayList<>();
        Map<String, String> kinds = new HashMap<>();
        List<String[]> conditions = new ArrayList<>();
        Marker sections = new Marker(string2, "<section class=\"section\""), headers = new Marker(string2, "<div class=\"section_header\"");
        Marker groups = new Marker(string2, "<div class=\"group\">"), footers = new Marker(string2, "<div class=\"group_footer\">");
        // Groups can hold groups. Without a footer for each of them only the last header is used.
        boolean nested = Qx.count(Pattern.compile("<div class=\"(?:group|roster)\">"), string2) == Qx.count(Pattern.compile("<div class=\"group_footer\">"), string2);
        List<Integer> open = new ArrayList<>();
        Matcher token = GROUP_TOKEN.matcher(string2);
        boolean more = nested && token.find();
        for (int i = 0; i < arrayList.size(); ++i) {
            String string3;
            int n = arrayList.get(i)[0];
            int n2 = arrayList.get(i)[1];
            int n3 = Qx.matchingDivEnd(string2, n2);
            if (n3 <= n2) {
                n3 = i + 1 < arrayList.size() ? arrayList.get(i + 1)[0] : string2.length();
            }
            if ((string3 = Qx.firstClean(VAR, string = string2.substring(n, Math.min(n3, string2.length())))).isEmpty()) continue;
            int n5 = sections.lastBefore(n);
            int n6 = headers.lastBefore(n);
            String string4 = Qx.boundedHeader(string2, n6, n);
            String string5 = Qx.firstClean(SECTION_NAME, string4);
            String string6 = Qx.code(CONDITION, string4, map);
            int n7 = groups.lastBefore(n);
            int n8 = footers.lastBefore(n);
            for (; more && token.start() <= n; more = token.find()) {
                if (token.group().startsWith("<section")) open.clear();
                else if (!token.group().contains("footer")) open.add(token.start());
                else if (!open.isEmpty()) open.remove(open.size() - 1);
            }
            if (!nested) {
                open.clear();
                if (n7 >= 0 && n7 > n8 && n7 > n5) open.add(n7);
            }
            String string8 = "", string9 = "";
            for (int start : open) {
                String string7 = Qx.boundedHeader(string2, start, n);
                String name = Qx.firstClean(GROUP_NAME, string7);
                if (!name.isEmpty()) string8 = name;
                string9 = Qx.and(string9, Qx.code(CONDITION, string7, map));
            }
            String string10 = Qx.code(CONDITION, string, map);
            String string11 = Qx.and(string6, string9);
            String string12 = Qx.and(string11, string10);
            String string13 = Qx.code(CALC, string, map);
            String string14 = Qx.firstClean(TYPE, string);
            String string15 = Qx.firstClean(TITLE, string);
            int n9 = Qx.count(VALIDATION, string);
            String string16 = Qx.firstClean(VALIDATION_MSG, string);
            ArrayList<String> arrayList3 = new ArrayList<>();
            ArrayList<String> arrayList4 = new ArrayList<>();
            Matcher matcher2 = OPTION.matcher(string);
            // Export every category: these values drive allowed-code validation.
            while (matcher2.find()) {
                arrayList3.add(Qx.clean(matcher2.group(1)));
                arrayList4.add(Qx.clean(matcher2.group(2)));
            }
            int n10 = Qx.count(Pattern.compile("class=\\\"option-value\\\"", 2), string);
            StringBuilder stringBuilder = new StringBuilder();
            StringBuilder stringBuilder2 = new StringBuilder();
            StringBuilder stringBuilder3 = new StringBuilder();
            for (int j = 0; j < arrayList3.size(); ++j) {
                if (j > 0) {
                    stringBuilder2.append(' ');
                    stringBuilder3.append('\u001d');
                }
                stringBuilder2.append(arrayList3.get(j));
                stringBuilder3.append(arrayList3.get(j)).append('\u001e').append(j < arrayList4.size() ? arrayList4.get(j) : "");
                if (j >= 8) continue;
                if (stringBuilder.length() > 0) {
                    stringBuilder.append(" | ");
                }
                stringBuilder.append(arrayList3.get(j)).append(' ').append(j < arrayList4.size() ? arrayList4.get(j) : "");
            }
            LinkedHashMap<String, String> linkedHashMap = new LinkedHashMap<>();
            linkedHashMap.put("qx_var", Qx.truncate(string3, 80));
            linkedHashMap.put("qx_section", Qx.truncate(string5, 200));
            linkedHashMap.put("qx_subsection", Qx.truncate(string8, 200));
            linkedHashMap.put("qx_type", Qx.truncate(string14, 60));
            linkedHashMap.put("qx_text", Qx.truncate(string15, 800));
            linkedHashMap.put("qx_section_enable", Qx.truncate(string6, 4000));
            linkedHashMap.put("qx_group_enable", Qx.truncate(string9, 4000));
            linkedHashMap.put("qx_item_enable", Qx.truncate(string10, 4000));
            linkedHashMap.put("qx_parent_enable", Qx.truncate(string11, 8000));
            linkedHashMap.put("qx_enable", Qx.truncate(string12, 12000));
            linkedHashMap.put("qx_enable_deps", "");
            linkedHashMap.put("qx_calc", Qx.truncate(string13, 8000));
            linkedHashMap.put("qx_nval", Integer.toString(n9));
            linkedHashMap.put("qx_valmsg", Qx.truncate(string16, 1000));
            linkedHashMap.put("qx_opts", Qx.truncate(stringBuilder.toString(), 4000));
            linkedHashMap.put("qx_optvals", stringBuilder2.toString());
            linkedHashMap.put("qx_optmap", stringBuilder3.toString());
            linkedHashMap.put("qx_nopts", Integer.toString(n10));
            kinds.put(string3, Qx.kind(string14));
            conditions.add(new String[]{string3, string6, string9, string10});
            arrayList2.add(linkedHashMap);
        }
        // Translated last: a condition may name a question that comes later in the file.
        for (int i = 0; i < arrayList2.size(); ++i) {
            String[] c = conditions.get(i);
            arrayList2.get(i).put("qx_section_tri", Qx.triExpression(c[1], c[0], kinds));
            arrayList2.get(i).put("qx_group_tri", Qx.triExpression(c[2], c[0], kinds));
            arrayList2.get(i).put("qx_item_tri", Qx.triExpression(c[3], c[0], kinds));
        }
        LinkedHashMap<String, String> linkedHashMap = new LinkedHashMap<>();
        for (Map<String, String> map2 : arrayList2) {
            String string17 = map2.getOrDefault("qx_var", "");
            string = map2.getOrDefault("qx_calc", "");
            if (string17.isEmpty() || string.isEmpty()) continue;
            linkedHashMap.put(string17, string);
        }
        Map<String, List<String>> names = new HashMap<>();
        for (Map<String, String> map3 : arrayList2) {
            map3.put("qx_enable_deps", Qx.truncate(Qx.dependencyClosure(map3.getOrDefault("qx_enable", ""), linkedHashMap, names), 12000));
        }
        return arrayList2;
    }

    /** Last position of a marker at or before increasing offsets, in one forward pass. */
    private static final class Marker {
        private final String text, marker;
        private int last = -1, next;
        Marker(String text, String marker) { this.text = text; this.marker = marker; this.next = text.indexOf(marker); }
        int lastBefore(int offset) {
            while (next >= 0 && next <= offset) { last = next; next = text.indexOf(marker, next + 1); }
            return last;
        }
    }

    static void writeCsv(Path path, Path path2) throws IOException {
        List<Map<String, String>> list = Qx.parse(path);
        try (BufferedWriter bufferedWriter = Files.newBufferedWriter(path2, StandardCharsets.UTF_8)) {
            for (int i = 0; i < HEADER.length; ++i) {
                if (i > 0) {
                    bufferedWriter.write(44);
                }
                bufferedWriter.write(Qx.csv(HEADER[i]));
            }
            bufferedWriter.newLine();
            for (Map<String, String> map : list) {
                for (int i = 0; i < HEADER.length; ++i) {
                    if (i > 0) {
                        bufferedWriter.write(44);
                    }
                    bufferedWriter.write(Qx.csv(map.getOrDefault(HEADER[i], "")));
                }
                bufferedWriter.newLine();
            }
        }
    }

    private static String dependencyClosure(String string, Map<String, String> map, Map<String, List<String>> names) {
        LinkedHashSet<String> linkedHashSet = new LinkedHashSet<>();
        Qx.collectDependencies(Qx.dependencyNames(string), map, names, linkedHashSet, new HashMap<>(), 0);
        return String.join(" ", linkedHashSet);
    }

    /**
     * Adds the names of a condition and of the calculated variables behind it, in reading order.
     * A calculated variable is followed again only when it is reached at a smaller depth than
     * before: another visit cannot add a name, and following every route multiplies the work
     * when calculated variables use each other.
     */
    private static void collectDependencies(List<String> list, Map<String, String> map, Map<String, List<String>> names, Set<String> set, Map<String, Integer> reached, int n) {
        if (n > 12) {
            return;
        }
        for (String name : list) {
            set.add(name);
            String calculation = map.get(name);
            if (calculation == null || reached.getOrDefault(name, Integer.MAX_VALUE) <= n) continue;
            reached.put(name, n);
            Qx.collectDependencies(names.computeIfAbsent(name, key -> Qx.dependencyNames(calculation)), map, names, set, reached, n + 1);
        }
    }

    /** The names in one expression, without quoted text, comments and C# words. */
    private static List<String> dependencyNames(String string) {
        List<String> list = new ArrayList<>();
        if (string == null || string.isEmpty()) return list;
        Matcher matcher = IDENT.matcher(QUOTED.matcher(Qx.stripComments(string)).replaceAll(" "));
        while (matcher.find()) {
            if (!Qx.isDependencyKeyword(matcher.group().toLowerCase(Locale.ROOT))) list.add(matcher.group());
        }
        return list;
    }

    private static boolean isDependencyKeyword(String string) {
        return string.equals("true") || string.equals("false") || string.equals("null") || string.equals("self") || string.equals("isanswered") || string.equals("missing") || string.equals("contains") || string.equals("value") || string.equals("year") || string.equals("month") || string.equals("day") || string.equals("where") || string.equals("sum") || string.equals("new") || string.equals("datetime") || string.equals("timespan") || string.equals("int") || string.equals("parse") || string.equals("quest") || string.equals("irnd") || string.equals("tostring") || string.equals("substring");
    }

    /** Question kind behind a condition: how the export stores it and what a missing answer means. */
    static String kind(String type) {
        String t = type == null ? "" : type.trim().toLowerCase(Locale.ROOT);
        if (t.startsWith("multi")) return t.contains("linked") || t.contains("combo") ? "positional" : t.contains("yes/no") ? "yesno" : "multi";
        if (t.startsWith("list") || t.startsWith("text list") || t.startsWith("textlist")) return "list";
        if (t.startsWith("text") || t.startsWith("barcode")) return "text";
        if (t.startsWith("string")) return "string";
        if (t.startsWith("numeric: integer") || t.startsWith("single") || t.startsWith("long")) return "integer";
        return "";
    }

    static String triExpression(String string, String string2) {
        return Qx.triExpression(string, string2, new HashMap<>());
    }

    static String triExpression(String string, String string2, Map<String, String> kinds) {
        try {
            return new TriParser(string, string2, kinds).parse();
        }
        catch (RuntimeException runtimeException) {
            return ".5";
        }
    }

    /** Split at an operator outside every bracket. Quoted text was replaced beforehand. */
    private static List<String> splitTop(String string, String string2) {
        ArrayList<String> arrayList = new ArrayList<>();
        int n = 0;
        int n2 = 0;
        for (int i = 0; i < string.length(); ++i) {
            n += Qx.bracket(string.charAt(i));
            if (n != 0 || !string.startsWith(string2, i)) continue;
            arrayList.add(string.substring(n2, i).trim());
            n2 = (i += string2.length() - 1) + 1;
        }
        arrayList.add(string.substring(n2).trim());
        return arrayList;
    }

    private static int bracket(char c) {
        return c == '(' || c == '[' || c == '{' ? 1 : c == ')' || c == ']' || c == '}' ? -1 : 0;
    }

    private static String stripOuter(String string) {
        String string2 = string.trim();
        while (Qx.balancedOuter(string2)) {
            string2 = string2.substring(1, string2.length() - 1).trim();
        }
        return string2;
    }

    private static boolean balancedOuter(String string) {
        if (string.length() < 2 || string.charAt(0) != '(' || string.charAt(string.length() - 1) != ')') {
            return false;
        }
        int n = 0;
        for (int i = 0; i < string.length(); ++i) {
            n += Qx.bracket(string.charAt(i));
            if (n <= 0 && i < string.length() - 1) {
                return false;
            }
        }
        return n == 0;
    }

    private static String stripComments(String string) {
        Matcher matcher = COMMENT.matcher(string);
        StringBuffer kept = new StringBuffer();
        while (matcher.find()) {
            matcher.appendReplacement(kept, Matcher.quoteReplacement(matcher.group(1) == null ? matcher.group() : " "));
        }
        return matcher.appendTail(kept).toString();
    }

    private static Map<String, String> parseAppendix(String string) {
        LinkedHashMap<String, String> linkedHashMap = new LinkedHashMap<>();
        Matcher matcher = APPENDIX.matcher(string);
        while (matcher.find()) {
            linkedHashMap.put(matcher.group(1), Qx.truncate(Qx.cleanCode(matcher.group(2)), 4000));
            // The numbers restart in every appendix; the link target is unique.
            Matcher entry = APPENDIX_ID.matcher(matcher.group(2));
            if (!entry.find()) continue;
            Matcher pre = APPENDIX_PRE.matcher(entry.group(2));
            linkedHashMap.put(entry.group(1), Qx.cleanCode(pre.find() ? pre.group(1) : entry.group(2)));
        }
        return linkedHashMap;
    }

    /** A condition or calculation in full, from the appendix when the preview shows only its start. */
    private static String code(Pattern pattern, String string, Map<String, String> map) {
        Matcher matcher = pattern.matcher(string == null ? "" : string);
        if (!matcher.find()) return "";
        Matcher more = MORE.matcher(matcher.group(1));
        if (!more.find()) return Qx.resolve(Qx.cleanCode(matcher.group(1)), map);
        String full = more.group(1) == null ? null : map.get(more.group(1));
        return full != null ? full : (Qx.cleanCode(matcher.group(1).substring(0, more.start())) + " " + CUT).trim();
    }

    private static String resolve(String string, Map<String, String> map) {
        String string2 = string == null ? "" : string.trim();
        Matcher matcher = Pattern.compile("^\\[([0-9]+)]$").matcher(string2);
        if (matcher.matches()) {
            return map.getOrDefault(matcher.group(1), string2);
        }
        return string2;
    }

    private static int matchingDivEnd(String string, int n) {
        Matcher matcher = DIV_TOKEN.matcher(string);
        matcher.region(n, string.length());
        int n2 = 1;
        while (matcher.find()) {
            String string2 = matcher.group().toLowerCase(Locale.ROOT);
            n2 = string2.startsWith("<div") ? ++n2 : --n2;
            if (n2 != 0) continue;
            return matcher.end();
        }
        return -1;
    }

    private static String boundedHeader(String string, int n, int n2) {
        if (n < 0 || n >= n2) {
            return "";
        }
        int n3 = Qx.indexQuestionStart(string, n);
        int n4 = n3 >= 0 && n3 < n2 ? n3 : n2;
        // The header is one div. A condition after it belongs to a static text or to a group inside.
        String header = string.substring(n, n4);
        int end = Qx.matchingDivEnd(header, header.indexOf('>') + 1);
        return end > 0 ? header.substring(0, end) : header;
    }

    private static int indexQuestionStart(String string, int n) {
        Matcher matcher = QUESTION_START.matcher(string);
        return matcher.find(Math.max(0, n)) ? matcher.start() : -1;
    }

    private static int count(Pattern pattern, String string) {
        int n = 0;
        Matcher matcher = pattern.matcher(string);
        while (matcher.find()) {
            ++n;
        }
        return n;
    }

    private static String firstClean(Pattern pattern, String string) {
        Matcher matcher = pattern.matcher((string == null ? "" : string));
        if (!matcher.find()) return "";
        return Qx.clean(matcher.group(1));
    }

    /** Comments end at a line break, so remove them before breaks are collapsed. */
    private static String cleanCode(String string) {
        return Qx.stripComments(Qx.decode(BREAK.matcher(string).replaceAll("\n"))).replaceAll("\\s+", " ").trim();
    }

    private static String and(String string, String string2) {
        String string3;
        String string4 = string == null ? "" : string.trim();
        string3 = string2 == null ? "" : string2.trim();
        if (string4.isEmpty()) {
            return string3;
        }
        if (string3.isEmpty()) {
            return string4;
        }
        return "(" + string4 + ") && (" + string3 + ")";
    }

    private static String clean(String string) {
        if (string == null || string.isEmpty()) {
            return "";
        }
        return Qx.decode(string).replaceAll("\\s+", " ").trim();
    }

    private static String decode(String string) {
        String string2 = Qx.decodeNumericEntities(HTML_TAG.matcher(string).replaceAll(" "));
        return string2.replace("&quot;", "\"").replace("&apos;", "'").replace("&#39;", "'").replace("&nbsp;", " ").replace("&lt;", "<").replace("&gt;", ">").replace("&amp;", "&");
    }

    private static String decodeNumericEntities(String string) {
        Matcher matcher = ENTITY_NUM.matcher(string);
        StringBuffer stringBuffer = new StringBuffer();
        while (matcher.find()) {
            String string2 = matcher.group(1);
            try {
                int n = string2.startsWith("x") || string2.startsWith("X") ? Integer.parseInt(string2.substring(1), 16) : Integer.parseInt(string2, 10);
                matcher.appendReplacement(stringBuffer, Matcher.quoteReplacement(new String(Character.toChars(n))));
            }
            catch (RuntimeException runtimeException) {
                matcher.appendReplacement(stringBuffer, Matcher.quoteReplacement(matcher.group()));
            }
        }
        matcher.appendTail(stringBuffer);
        return stringBuffer.toString();
    }

    private static String csv(String string) {
        String string2 = string == null ? "" : string;
        string2 = string2.replace("\r", " ").replace("\n", " ").replace("\t", " ");
        return "\"" + string2.replace("\"", "\"\"") + "\"";
    }

    private static String truncate(String string, int n) {
        if (string == null) {
            return "";
        }
        if (string.length() <= n) return string;
        // Never cut a surrogate pair (emoji, some scripts) in half: UTF-8 cannot store half of one.
        return string.substring(0, Character.isHighSurrogate(string.charAt(n - 1)) ? n - 1 : n);
    }

    /**
     * Translates one C# condition into a Stata expression with the values 0, 1 and .5 (unknown).
     * A multi-select has no column of its own. Where its shape in the file matters, the result
     * holds suso_mhas(q,code), suso_mcnt(q), suso_mno(q,code) or suso_mcntno(q); the ado replaces
     * them by looking at the data, and Stata rejects them when that step is left out.
     */
    private static final class TriParser {
        private static final String NUM = "-?\\s*[0-9]+(?:\\.[0-9]+)?";
        private static final String INT = "-?\\s*[0-9]+";
        private static final String LIT = "\\uE000[0-9]+\\uE001";
        private static final String OP = "(==|!=|<=|>=|<|>)";
        private static final Pattern NOT_STATA = Pattern.compile("[@\\[\\]{};?$'\"^%]|=>|\\b(?:new|null)\\b|[A-Za-z0-9_)]\\s*\\.\\s*[A-Za-z_]|\\)\\s*[A-Za-z0-9_]"
                + "|\\b(?!(?:missing|inlist|inrange|abs|floor|ceil|real)\\b)[A-Za-z_][A-Za-z0-9_]*\\s*\\(");
        /** A member of a question other than the calls that accept an unanswered one. */
        private static final Pattern MEMBER = Pattern.compile("(?<![A-Za-z0-9_.])" + ID
                + "\\s*(?:\\[|\\.(?!\\s*(?:HasValue|InList|InRange|IsNoneOf|ContainsAny|ContainsAll|ContainsOnly|ContainsAnyOtherThan)\\b))");
        private final String self;
        private final String input;
        private final Map<String, String> kinds;
        private final List<String> literals = new ArrayList<>();
        /** Where the part translated last stops with an error in C#: "" never, else 0, .5 (possibly) or 1 per interview. */
        private String stops = "";
        /** An error can meet a part that is true without it. */
        private boolean mixed;

        TriParser(String string, String string2, Map<String, String> kinds) {
            this.self = string2 == null ? "" : string2.trim();
            this.kinds = kinds;
            // Quoted text is set aside: it may hold brackets, operators or the word self.
            Matcher matcher = QUOTED.matcher(Qx.stripComments(string == null ? "" : string));
            StringBuffer kept = new StringBuffer();
            while (matcher.find()) {
                this.literals.add(TriParser.literal(matcher.group()));
                matcher.appendReplacement(kept, "\uE000" + (this.literals.size() - 1) + "\uE001");
            }
            this.input = matcher.appendTail(kept).toString().trim();
        }

        String parse() {
            if (this.input.isEmpty()) {
                return "1";
            }
            if (this.input.indexOf(CUT) >= 0) {
                return ".5";
            }
            String value = this.parseExpr(this.input, false);
            // An error makes the whole condition false, whatever its other parts say.
            if (this.mixed && !this.stops.isEmpty()) value = "min((" + value + "),((1-(" + this.stops + "))))";
            Matcher matcher = Pattern.compile("\uE000([0-9]+)\uE001").matcher(value);
            StringBuffer out = new StringBuffer();
            while (matcher.find()) {
                matcher.appendReplacement(out, Matcher.quoteReplacement(this.literals.get(Integer.parseInt(matcher.group(1)))));
            }
            return matcher.appendTail(out).toString();
        }

        /** C# text as a Stata expression in which no character can start a macro or end a string. */
        private static String literal(String quoted) {
            List<String> parts = new ArrayList<>();
            StringBuilder run = new StringBuilder();
            for (int i = 1; i < quoted.length() - 1; ++i) {
                char c = quoted.charAt(i);
                if (c == '\\' && i + 1 < quoted.length() - 1 && "\"\\'nrt".indexOf(quoted.charAt(i + 1)) >= 0) {
                    c = quoted.charAt(++i);
                    c = c == 'n' ? '\n' : c == 'r' ? '\r' : c == 't' ? '\t' : c;
                }
                if (c >= ' ' && "\"'`$".indexOf(c) < 0) {
                    run.append(c);
                    continue;
                }
                if (run.length() > 0) parts.add("\"" + run + "\"");
                run.setLength(0);
                parts.add("char(" + (int) c + ")");
            }
            if (run.length() > 0 || parts.isEmpty()) parts.add("\"" + run + "\"");
            return parts.size() == 1 ? parts.get(0) : "(" + String.join("+", parts) + ")";
        }

        /** negated: below an odd number of !, where a C# error (condition false) counts as 1. */
        private String parseExpr(String string, boolean negated) {
            String string2 = Qx.stripOuter(string.trim());
            // ? : and ?? bind last of all, so nothing beside them may be split off.
            if (TriParser.choice(string2)) return this.unread(string2);
            // C# binds & tighter than ^, then |, all tighter than &&, and || last.
            for (String operator : new String[]{"||", "&&", "|", "^", "&"}) {
                List<String> list = Qx.splitTop(string2, operator);
                if (list.size() > 1) {
                    return operator.equals("^") ? this.unread(string2) : this.combine(list, operator, negated);
                }
            }
            if (string2.startsWith("!") && !string2.startsWith("!=")) {
                return "(1-(" + this.parseExpr(string2.substring(1), !negated) + "))";
            }
            return this.atom(string2, negated);
        }

        private String combine(List<String> list, String operator, boolean negated) {
            boolean or = operator.startsWith("|");
            List<String> values = new ArrayList<>(), errors = new ArrayList<>();
            for (String part : list) {
                values.add(this.parseExpr(part, negated));
                errors.add(this.stops);
            }
            String string = values.get(0), stop = "";
            for (int i = 1; i < values.size(); ++i) {
                string = (or ? "max" : "min") + "((" + string + "),(" + values.get(i) + "))";
            }
            for (int i = values.size() - 1; i >= 0; --i) {
                String value = values.get(i), own = errors.get(i);
                // The last part of || is false after an error anyway; | always reads every part.
                this.mixed |= or != negated && !own.isEmpty() && (operator.length() == 1 || i < values.size() - 1);
                if (stop.equals(own)) continue;
                // || and && do not reach the parts after the one that decides.
                if (!stop.isEmpty() && operator.length() == 2) stop = "min((" + (or ? "(1-(" + value + "))" : value) + "),(" + stop + "))";
                if (!own.isEmpty()) stop = stop.isEmpty() ? own : "max((" + own + "),(" + stop + "))";
            }
            this.stops = stop;
            return string;
        }
        /** ? of a choice or ?? outside every bracket; ?. and ?[ belong to one value. */
        private static boolean choice(String string) {
            int n = 0;
            for (int i = 0; i < string.length(); ++i) {
                n += Qx.bracket(string.charAt(i));
                if (n == 0 && string.charAt(i) == '?' && !string.substring(i + 1).matches("(?s)(?:\\.[A-Za-z_]|\\[).*")) return true;
            }
            return false;
        }

        private void stop(String test) {
            this.stops = this.stops.isEmpty() ? test : "max((" + this.stops + "),(" + test + "))";
        }

        /** Not translated. A member of an unanswered question could still be an error. */
        private String unread(String string) {
            this.stops = "";
            Set<String> names = new LinkedHashSet<>();
            Matcher matcher = MEMBER.matcher(string);
            while (matcher.find()) {
                String v = matcher.group(1);
                if (this.kinds.containsKey(v) && !this.kind(v).equals("yesno") && names.add(v)) this.stop("cond(missing(" + v + "),(.5),0)");
            }
            return ".5";
        }

        private String atom(String string, boolean negated) {
            String string4 = Qx.stripOuter(string.trim());
            this.stops = "";
            if (string4.isEmpty()) {
                return "1";
            }
            Matcher matcher = TriParser.match("(.*(?:\\)|\\.HasValue))\\s*(==|!=)\\s*(true|false)", string4);
            if (matcher != null) {
                return matcher.group(2).equals("==") == matcher.group(3).equals("true") ? this.parseExpr(matcher.group(1), negated)
                        : "(1-(" + this.parseExpr(matcher.group(1), !negated) + "))";
            }
            ArrayList<String> arrayList = new ArrayList<>();
            matcher = Pattern.compile("!?IsAnswered\\(\\s*([A-Za-z_][A-Za-z0-9_]*)\\s*\\)", 2).matcher(string4);
            while (matcher.find()) {
                arrayList.add(matcher.group(1));
            }
            String string5 = string4;
            string5 = string5.replaceAll("(?i)==\\s*true\\b", "==1");
            string5 = string5.replaceAll("(?i)==\\s*false\\b", "==0");
            string5 = string5.replaceAll("(?i)!=\\s*true\\b", "!=1");
            string5 = string5.replaceAll("(?i)!=\\s*false\\b", "!=0");
            string5 = string5.replaceAll("(?i)\\btrue\\b", "1");
            string5 = string5.replaceAll("(?i)\\bfalse\\b", "0");
            if (!this.self.isEmpty()) {
                string5 = string5.replaceAll("(?i)\\bself\\b", Matcher.quoteReplacement(this.self));
            }
            string5 = string5.replaceAll("(?<![A-Za-z0-9_.])([0-9]+(?:\\.[0-9]+)?)[mMdDfFlL]\\b", "$1");
            String special = this.special(string5, negated);
            if (special != null) {
                return special.equals(".5") ? this.unread(string5) : special;
            }
            if (this.containsUnsupported(string4)) {
                return this.unread(string5);
            }
            string5 = string5.replaceAll("(?i)!IsAnswered\\(\\s*([A-Za-z_][A-Za-z0-9_]*)\\s*\\)", "missing($1)");
            string5 = string5.replaceAll("(?i)IsAnswered\\(\\s*([A-Za-z_][A-Za-z0-9_]*)\\s*\\)", "!missing($1)");
            string5 = string5.replaceAll("(?i)([A-Za-z_][A-Za-z0-9_]*)\\.InList\\(\\s*([-0-9., ]+?)\\s*\\)", "inlist($1,$2)");
            string5 = string5.replaceAll("(?i)([A-Za-z_][A-Za-z0-9_]*)\\.InRange\\(\\s*([-0-9.]+)\\s*,\\s*([-0-9.]+)\\s*\\)", "inrange($1,$2,$3)");
            string5 = string5.replace("Math.Abs(", "abs(").replace("Math.Floor(", "floor(").replace("Math.Ceiling(", "ceil(");
            string5 = string5.trim();
            if (string5.contains("&") || string5.contains("|") || NOT_STATA.matcher(string5).find()) {
                return this.unread(string5);
            }
            Matcher matcher2 = IDENT.matcher(string5);
            ArrayList<String> arrayList2 = new ArrayList<>();
            while (matcher2.find()) {
                String string3 = matcher2.group();
                String string7 = string3.toLowerCase(Locale.ROOT);
                // A question may be named max or round; only a call is the function.
                if (this.isReservedIdentifier(string7) && string5.startsWith("(", matcher2.end()) || arrayList.stream().anyMatch(string2 -> string2.equalsIgnoreCase(string3)) || arrayList2.contains(string3)) continue;
                arrayList2.add(string3);
            }
            // C# drops the remainder when it divides two whole numbers; Stata keeps it.
            if (string5.contains("/") && !string5.matches(".*[0-9]\\.[0-9].*") && !arrayList2.isEmpty()
                    && arrayList2.stream().allMatch(v -> this.kind(v).equals("integer"))) {
                return ".5";
            }
            if (this.isNullSafeEqualityAtom(string5) || string5.matches("!?missing\\([A-Za-z_][A-Za-z0-9_]*\\)|in(?:list|range)\\([^()]*\\)")) {
                return "((" + string5 + ")!=0)";
            }
            if (this.isSimpleBooleanIdentifier(string5)) {
                return "cond(missing(" + string5 + "),0,(" + string5 + "!=0))";
            }
            StringBuilder string3 = new StringBuilder();
            for (String string8 : arrayList2) {
                if (string3.length() > 0) {
                    string3.append(" | ");
                }
                string3.append("missing(").append(string8).append(')');
            }
            // Stata rejects missing() nested inside missing() with r(198).
            boolean hasMissing = string5.contains("missing(");
            if (string3.length() == 0) {
                return hasMissing ? "((" + string5 + ")!=0)" : "cond(missing((" + string5 + ")), .5, ((" + string5 + ")!=0))";
            }
            return "cond((" + String.valueOf(string3) + ")" + (hasMissing ? "" : " | missing((" + string5 + "))")
                    + ", .5, ((" + string5 + ")!=0))";
        }

        private static Matcher match(String regex, String string) {
            Matcher matcher = Pattern.compile(regex, Pattern.DOTALL).matcher(string);
            return matcher.matches() ? matcher : null;
        }

        private String kind(String variable) {
            return this.kinds.getOrDefault(variable, "");
        }

        /** Column of one option: the export names a negative code with n, so -98 is q__n98. */
        private static String column(String variable, String code) {
            return variable + "__" + code.replaceAll("\\s", "").replace('-', 'n');
        }

        /** Calls and comparisons whose C# meaning depends on the question type or on a missing answer; null: none. */
        private String special(String string, boolean negated) {
            String error = negated ? "1" : "0";
            Matcher m = TriParser.match(ID + "(?:\\.(Yes|No|Missing))?\\.(ContainsAnyOtherThan|ContainsAny|ContainsAll|ContainsOnly|Contains|InList|InRange|IsNoneOf)\\(([^()]*)\\)", string);
            if (m != null) {
                return this.call(m.group(1), m.group(2) == null ? "" : m.group(2), m.group(3), m.group(4).trim(), negated);
            }
            m = TriParser.match(ID + "(?:\\.(Yes|No))?\\.(?:Length|Count\\(\\))\\s*" + OP + "\\s*(" + INT + ")", string);
            if (m != null) {
                String v = m.group(1), set = m.group(2) == null ? "" : m.group(2), k = this.kind(v), test = m.group(3) + m.group(4);
                if (k.equals("text") || k.equals("string")) {
                    this.stop("cond(" + v + "==\"\"," + (k.equals("text") ? "1" : ".5") + ",0)");
                    return set.isEmpty() ? "cond(" + v + "==\"\"," + (k.equals("text") ? error : ".5") + ",((ustrlen(" + v + ")" + test + ")!=0))" : ".5";
                }
                String n = (set.equals("No") ? "suso_mcntno(" : "suso_mcnt(") + v + ")";
                if (!set.isEmpty()) {
                    return k.isEmpty() || k.equals("yesno") ? "cond(missing(" + n + "),.5,((" + n + test + ")!=0))" : ".5";
                }
                this.stop("cond(missing(" + n + "),.5," + n + "==0)");
                return k.equals("multi") || k.equals("positional") || k.equals("list")
                        ? "cond(missing(" + n + "),.5,cond(" + n + "==0," + error + ",((" + n + test + ")!=0)))" : ".5";
            }
            m = TriParser.match(ID + "\\[\\s*(" + INT + ")\\s*\\](?:\\.(IsYes|IsNo|IsMissing)\\(\\)|\\s*(==|!=)\\s*([01]))", string);
            if (m != null) {
                if (!this.kind(m.group(1)).isEmpty() && !this.kind(m.group(1)).equals("yesno")) return ".5";
                String c = TriParser.column(m.group(1), m.group(2)), yes = "inrange(" + c + ",1,999999999)";
                if ("IsMissing".equals(m.group(3))) return "((missing(" + c + "))!=0)";
                if (m.group(3) != null) return m.group(3).equals("IsYes") ? "((" + yes + "==1)!=0)" : "((" + c + "==0)!=0)";
                return m.group(5).equals("1") ? "((" + yes + m.group(4) + "1)!=0)" : "((" + c + m.group(4) + "0)!=0)";
            }
            m = TriParser.match(ID + "\\s*(==|!=)\\s*null", string);
            if (m == null && (m = TriParser.match("null\\s*(==|!=)\\s*" + ID, string)) != null) {
                return this.special(m.group(2) + m.group(1) + "null", negated);
            }
            if (m != null) {
                String is = m.group(2).equals("==") ? "" : "!";
                // A calculated text can be empty without being null; the export shows both as an empty cell.
                return this.kind(m.group(1)).equals("yesno") ? ".5" : this.kind(m.group(1)).equals("string")
                        ? "cond(missing(" + m.group(1) + "),.5," + (is.isEmpty() ? "0" : "1") + ")" : "((" + is + "missing(" + m.group(1) + "))!=0)";
            }
            if ((m = TriParser.match(ID + "\\.HasValue", string)) != null) {
                return "((!missing(" + m.group(1) + "))!=0)";
            }
            if ((m = TriParser.match("[Ss]tring\\.IsNullOr(?:Empty|WhiteSpace)\\(\\s*" + ID + "\\s*\\)", string)) != null) {
                return "((missing(" + m.group(1) + "))!=0)";
            }
            m = TriParser.match(ID + "\\s*(==|!=)\\s*\\uE000([0-9]+)\\uE001", string);
            if (m != null && this.literals.get(Integer.parseInt(m.group(3))).equals("\"\"")) {
                // An unanswered text is null, which differs from "" in C#.
                return "cond(" + m.group(1) + "==\"\",.5," + (m.group(2).equals("==") ? "0" : "1") + ")";
            }
            m = Pattern.compile("\\b" + ID + "\\.Value\\b(?!\\s*\\.)").matcher(string);
            if (m.find()) {
                // .Value of an unanswered question is an error in C#.
                String plain = m.replaceAll("$1");
                m.reset();
                LinkedHashSet<String> names = new LinkedHashSet<>();
                while (m.find()) names.add(m.group(1));
                String inner = this.atom(plain, negated), none = "missing(" + String.join(",", names) + ")";
                this.stop(none);
                return "cond(" + none + "," + error + "," + inner + ")";
            }
            m = Pattern.compile("\\b[Ii]nt(?:32)?\\.Parse\\(\\s*" + ID + "\\s*\\)").matcher(string);
            if (m.find()) {
                // So is Parse() of a text that is not a whole number.
                String number = "real(" + m.group(1) + ")", inner = this.atom(string.replace(m.group(), number), negated);
                String none = "(missing(" + number + ")|" + number + "!=floor(" + number + "))";
                this.stop(none);
                return "cond(" + none + "," + error + "," + inner + ")";
            }
            return null;
        }

        private String call(String v, String set, String function, String arguments, boolean negated) {
            Matcher array = TriParser.match("new\\s*(?:int|double|decimal|string)?\\s*\\[\\s*\\]\\s*\\{(.*)\\}", arguments);
            String[] args = (array == null ? arguments : array.group(1)).trim().split("\\s*,\\s*", -1);
            boolean numbers = true, codes = true, texts = true, names = true;
            for (int i = 0; i < args.length; ++i) {
                numbers &= args[i].matches(NUM);
                codes &= args[i].matches(INT);
                texts &= args[i].matches(LIT);
                names &= args[i].matches(NUM + "|" + ID);
                if (args[i].matches(NUM)) args[i] = args[i].replaceAll("\\s", "");
            }
            String k = this.kind(v);
            if (function.equals("InList") || function.equals("InRange") || function.equals("IsNoneOf")) {
                if (!set.isEmpty()) return ".5";
                if (function.equals("InRange")) {
                    if (args.length != 2 || !names) return ".5";
                    if (numbers) return null;
                    String known = v + (args[0].matches(NUM) ? "" : "," + args[0]) + (args[1].matches(NUM) ? "" : "," + args[1]);
                    return "cond(missing(" + known + "),0,(inrange(" + v + "," + args[0] + "," + args[1] + ")!=0))";
                }
                if (numbers && function.equals("InList") && array == null) return null;
                if (numbers) return "((" + (function.equals("InList") ? "" : "!") + "inlist(" + v + "," + String.join(",", args) + "))!=0)";
                return texts && function.equals("InList") ? "((" + v + "==" + String.join("|" + v + "==", args) + ")!=0)" : ".5";
            }
            boolean yesno = k.equals("yesno") || k.isEmpty() && !set.isEmpty();
            if (function.equals("Contains") && args.length == 1 && array == null) {
                if (texts && set.isEmpty() && k.matches("|text|string")) {
                    String has = "((strpos(" + v + "," + args[0] + ")>0)!=0)";
                    this.stop("cond(" + v + "==\"\"," + (k.equals("text") ? "1" : ".5") + ",0)");
                    return negated ? "cond(" + v + "==\"\"," + (k.equals("text") ? "1" : ".5") + "," + has + ")" : has;
                }
                if (!codes || k.equals("list")) return ".5";
                String column = TriParser.column(v, args[0]);
                if (set.equals("Missing")) return yesno ? "((missing(" + column + "))!=0)" : ".5";
                if (set.equals("No")) return yesno ? "((" + column + "==0)!=0)" : ".5";
                // With nothing selected the array is null and Contains() an error; not so for a yes/no question.
                if (!yesno) this.stop("cond(missing(" + v + ")," + (k.isEmpty() ? ".5" : "1") + ",0)");
                if (k.equals("positional")) {
                    String has = "suso_mhas(" + v + "," + args[0] + ")";
                    return (negated ? "cond(suso_mcnt(" + v + ")==0,1," : "") + "cond(missing(" + has + "),.5,((" + has + "==1)!=0))" + (negated ? ")" : "");
                }
                // An ordered question holds the rank (1, 2, 3 ...) instead of 1.
                String has = "((inrange(" + column + ",1,999999999)==1)!=0)";
                if (!negated || yesno) return has;
                return (k.isEmpty() ? "" : "cond(missing(" + v + "),1,") + "cond(missing(" + column + "),.5," + has + ")" + (k.isEmpty() ? "" : ")");
            }
            if (!codes || set.equals("Missing") || !(set.isEmpty() ? k.matches("|multi|positional") : yesno)) {
                return ".5";
            }
            List<String> tokens = new ArrayList<>();
            for (String code : new LinkedHashSet<>(java.util.Arrays.asList(args))) {
                tokens.add((set.equals("No") ? "suso_mno(" : "suso_mhas(") + v + "," + code + ")");
            }
            String count = (set.equals("No") ? "suso_mcntno(" : "suso_mcnt(") + v + ")", test;
            if (function.equals("ContainsAny")) test = String.join("==1|", tokens) + "==1";
            else if (function.equals("ContainsAnyOtherThan")) test = count + ">" + String.join("+", tokens);
            else test = String.join("==1&", tokens) + "==1" + (function.equals("ContainsOnly") ? "&" + count + "==" + args.length : "");
            return "cond(missing(" + String.join(",", tokens) + "," + count + "),.5,((" + test + ")!=0))";
        }

        private boolean isNullSafeEqualityAtom(String string) {
            String string2 = string.trim();
            if (!string2.contains("==") && !string2.contains("!=")) {
                return false;
            }
            String string3 = string2.replace("!=", "");
            return !string3.contains("<") && !string3.contains(">") && !string2.contains("+") && !string2.contains("*") && !string2.contains("/");
        }

        private boolean isSimpleBooleanIdentifier(String string) {
            return string.trim().matches("[A-Za-z_][A-Za-z0-9_]*");
        }

        private boolean containsUnsupported(String string) {
            String string2 = string.toLowerCase(Locale.ROOT);
            return string2.contains("?") || string2.contains("new[]{") || string2.contains(".where(") || string2.contains(".sum(") || string2.contains(".value.") || string2.contains("datetime") || string2.contains("timespan") || string2.contains("@rowcode");
        }

        private boolean isReservedIdentifier(String string) {
            return string.equals("missing") || string.equals("cond") || string.equals("min") || string.equals("max") || string.equals("inlist") || string.equals("inrange") || string.equals("abs") || string.equals("floor") || string.equals("ceil") || string.equals("int") || string.equals("round") || string.equals("real") || string.equals("true") || string.equals("false") || string.equals("self") || string.equals("isanswered");
        }
    }
}
