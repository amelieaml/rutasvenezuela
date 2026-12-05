import net.sf.jasperreports.engine.*;
import net.sf.jasperreports.engine.export.HtmlExporter;
import net.sf.jasperreports.engine.export.HtmlResourceHandler;
import net.sf.jasperreports.export.SimpleExporterInput;
import net.sf.jasperreports.export.SimpleHtmlExporterOutput;
import net.sf.jasperreports.export.SimpleHtmlReportConfiguration;

import java.io.File;
import java.sql.Connection;
import java.sql.DriverManager;
import java.util.Base64;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

public class JasperRunner {

    public static void main(String[] args) throws Exception {
        if (args.length < 1) {
            System.err.println("Uso: JasperRunner <compile|render> ...");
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
            String jasperPath = args[1];
            String format = args[2].toLowerCase(Locale.ROOT);
            String outPath = args[3];
            String jdbcUrl = args[4];
            String user = args[5];
            String pass = args[6];

            Map<String, Object> params = new HashMap<String, Object>();
            params.put(JRParameter.REPORT_LOCALE, new Locale("es", "VE"));
            for (int i = 7; i < args.length; i++) {
                String arg = args[i];
                int eq = arg.indexOf('=');
                if (eq > 0) {
                    String k = arg.substring(0, eq).trim();
                    String v = arg.substring(eq + 1);
                    params.put(k, (v == null || v.isEmpty()) ? null : v);
                }
            }

            renderReport(jasperPath, format, outPath, jdbcUrl, user, pass, params);
            return;
        }

        System.err.println("Modo desconocido: " + mode);
        System.exit(1);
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
}
