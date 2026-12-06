import net.sf.jasperreports.engine.*;
import net.sf.jasperreports.engine.export.HtmlExporter;
import net.sf.jasperreports.engine.export.HtmlResourceHandler;
import net.sf.jasperreports.engine.util.JRLoader;
import net.sf.jasperreports.export.SimpleExporterInput;
import net.sf.jasperreports.export.SimpleHtmlExporterOutput;
import net.sf.jasperreports.export.SimpleHtmlReportConfiguration;

import java.io.File;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.sql.*;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class JasperRunner {

    private static final Pattern PARAM_PATTERN = Pattern.compile("\\$P\\{([A-Za-z0-9_]+)\\}");

    public static void main(String[] args) throws Exception {
        if (args.length < 1) {
            System.err.println("Uso: JasperRunner <compile|render|data> ...");
            System.exit(1);
        }

        String mode = args[0];
        if ("compile".equalsIgnoreCase(mode)) {
            if (args.length < 3) {
                System.err.println("Uso: JasperRunner compile <jrxml_dir> <jasper_dir>");
                System.exit(1);
            }
            compileAll(new File(args[1]), new File(args[2]));
            return;
        }

        if ("render".equalsIgnoreCase(mode)) {
            if (args.length < 7) {
                System.err.println("Uso: JasperRunner render <jasper_file> <pdf|html> <out_file> <jdbc_url> <user> <pass> [k=v ...]");
                System.exit(1);
            }
            renderReport(args[1], args[2].toLowerCase(Locale.ROOT), args[3], args[4], args[5], args[6], parseParams(args, 7));
            return;
        }

        if ("data".equalsIgnoreCase(mode)) {
            if (args.length < 6) {
                System.err.println("Uso: JasperRunner data <jasper_file> <out_json> <jdbc_url> <user> <pass> [k=v ...]");
                System.exit(1);
            }
            exportQueryData(args[1], args[2], args[3], args[4], args[5], parseParams(args, 6));
            return;
        }

        System.err.println("Modo desconocido: " + mode);
        System.exit(1);
    }

    private static Map<String, Object> parseParams(String[] args, int startIdx) {
        Map<String, Object> params = new HashMap<String, Object>();
        params.put(JRParameter.REPORT_LOCALE, new Locale("es", "VE"));
        for (int i = startIdx; i < args.length; i++) {
            String arg = args[i];
            int eq = arg.indexOf('=');
            if (eq > 0) {
                String k = arg.substring(0, eq).trim();
                String v = arg.substring(eq + 1);
                params.put(k, (v == null || v.isEmpty()) ? null : v);
            }
        }
        return params;
    }

    private static void compileAll(File jrxmlDir, File jasperDir) throws Exception {
        if (!jasperDir.exists()) {
            jasperDir.mkdirs();
        }
        File[] files = jrxmlDir.listFiles();
        if (files == null) {
            throw new IllegalArgumentException("Directorio invalido: " + jrxmlDir.getAbsolutePath());
        }
        int count = 0;
        for (File f : files) {
            if (f.isFile() && f.getName().toLowerCase(Locale.ROOT).endsWith(".jrxml")) {
                String base = f.getName().substring(0, f.getName().length() - 6);
                File out = new File(jasperDir, base + ".jasper");
                JasperCompileManager.compileReportToFile(f.getAbsolutePath(), out.getAbsolutePath());
                System.out.println("Compilado: " + out.getName());
                count++;
            }
        }
        System.out.println("Total compilados: " + count);
    }

    private static void renderReport(
            String jasperPath,
            String format,
            String outPath,
            String jdbcUrl,
            String user,
            String pass,
            Map<String, Object> params
    ) throws Exception {
        Class.forName("oracle.jdbc.OracleDriver");
        File outFile = new File(outPath);
        if (outFile.getParentFile() != null) {
            outFile.getParentFile().mkdirs();
        }

        try (Connection conn = DriverManager.getConnection(jdbcUrl, user, pass)) {
            JasperPrint print = JasperFillManager.fillReport(jasperPath, params, conn);

            if ("pdf".equals(format)) {
                JasperExportManager.exportReportToPdfFile(print, outFile.getAbsolutePath());
                return;
            }

            if ("html".equals(format)) {
                HtmlExporter exporter = new HtmlExporter();
                exporter.setExporterInput(new SimpleExporterInput(print));

                final Map<String, String> images = new HashMap<String, String>();
                SimpleHtmlExporterOutput output = new SimpleHtmlExporterOutput(outFile, "UTF-8");
                output.setImageHandler(new HtmlResourceHandler() {
                    @Override
                    public void handleResource(String id, byte[] data) {
                        images.put(id, "data:image/png;base64," + Base64.getEncoder().encodeToString(data));
                    }

                    @Override
                    public String getResourcePath(String id) {
                        String uri = images.get(id);
                        return uri != null ? uri : id;
                    }
                });

                SimpleHtmlReportConfiguration cfg = new SimpleHtmlReportConfiguration();
                cfg.setWhitePageBackground(Boolean.FALSE);
                cfg.setRemoveEmptySpaceBetweenRows(Boolean.TRUE);

                exporter.setExporterOutput(output);
                exporter.setConfiguration(cfg);
                exporter.exportReport();
                return;
            }

            throw new IllegalArgumentException("Formato no soportado: " + format);
        }
    }

    private static void exportQueryData(
            String jasperPath,
            String outJsonPath,
            String jdbcUrl,
            String user,
            String pass,
            Map<String, Object> params
    ) throws Exception {
        Class.forName("oracle.jdbc.OracleDriver");
        JasperReport report = (JasperReport) JRLoader.loadObjectFromFile(jasperPath);
        JRQuery jrQuery = report.getQuery();
        if (jrQuery == null || jrQuery.getText() == null) {
            Files.write(new File(outJsonPath).toPath(), "[]".getBytes(StandardCharsets.UTF_8));
            return;
        }

        String rawSql = jrQuery.getText();
        List<String> bindNames = new ArrayList<String>();
        Matcher m = PARAM_PATTERN.matcher(rawSql);
        StringBuffer sb = new StringBuffer();
        while (m.find()) {
            bindNames.add(m.group(1));
            m.appendReplacement(sb, "?");
        }
        m.appendTail(sb);
        String jdbcSql = sb.toString();

        File outFile = new File(outJsonPath);
        if (outFile.getParentFile() != null) {
            outFile.getParentFile().mkdirs();
        }

        StringBuilder json = new StringBuilder();
        json.append("[");
        try (Connection conn = DriverManager.getConnection(jdbcUrl, user, pass);
             PreparedStatement ps = conn.prepareStatement(jdbcSql)) {
            for (int i = 0; i < bindNames.size(); i++) {
                Object val = params.get(bindNames.get(i));
                if (val == null) {
                    ps.setNull(i + 1, Types.VARCHAR);
                } else {
                    ps.setString(i + 1, String.valueOf(val));
                }
            }
            try (ResultSet rs = ps.executeQuery()) {
                ResultSetMetaData md = rs.getMetaData();
                int cols = md.getColumnCount();
                boolean firstRow = true;
                while (rs.next()) {
                    if (!firstRow) json.append(",");
                    firstRow = false;
                    json.append("{");
                    for (int c = 1; c <= cols; c++) {
                        if (c > 1) json.append(",");
                        String colName = md.getColumnLabel(c);
                        Object v = rs.getObject(c);
                        json.append("\"").append(escapeJson(colName)).append("\":");
                        if (v == null) {
                            json.append("null");
                        } else if (v instanceof Number) {
                            if (v instanceof BigDecimal) {
                                BigDecimal bd = ((BigDecimal) v).stripTrailingZeros();
                                json.append(bd.scale() <= 0 ? bd.toPlainString() : ((BigDecimal) v).toPlainString());
                            } else {
                                json.append(v.toString());
                            }
                        } else {
                            json.append("\"").append(escapeJson(String.valueOf(v))).append("\"");
                        }
                    }
                    json.append("}");
                }
            }
        }
        json.append("]");
        Files.write(outFile.toPath(), json.toString().getBytes(StandardCharsets.UTF_8));
    }

    private static String escapeJson(String s) {
        StringBuilder out = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); i++) {
            char ch = s.charAt(i);
            switch (ch) {
                case '"': out.append("\\\""); break;
                case '\\': out.append("\\\\"); break;
                case '\b': out.append("\\b"); break;
                case '\f': out.append("\\f"); break;
                case '\n': out.append("\\n"); break;
                case '\r': out.append("\\r"); break;
                case '\t': out.append("\\t"); break;
                default:
                    if (ch < 0x20) {
                        out.append(String.format("\\u%04x", (int) ch));
                    } else {
                        out.append(ch);
                    }
            }
        }
        return out.toString();
    }
}
