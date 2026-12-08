package gui;

import java.awt.BorderLayout;
import java.awt.Color;
import java.awt.Component;
import java.awt.Dimension;
import java.awt.Font;
import java.awt.GraphicsEnvironment;
import java.awt.GridLayout;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import java.util.Map;

import javax.swing.BorderFactory;
import javax.swing.JButton;
import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JPanel;
import javax.swing.JScrollPane;
import javax.swing.JSplitPane;
import javax.swing.JTable;
import javax.swing.JTextArea;
import javax.swing.SwingConstants;
import javax.swing.SwingUtilities;
import javax.swing.table.DefaultTableCellRenderer;
import javax.swing.table.DefaultTableModel;

import cartago.Artifact;
import cartago.OPERATION;
import cartago.ObsProperty;

/**
 * Artefacto CArtAgO con interfaz grafica Swing para registrar y visualizar
 * en tiempo real el ciclo de vida de las incidencias gestionadas mediante
 * el protocolo FIPA Recruiting.
 */
public class RegistroIncidencias extends Artifact {

    private static final DateTimeFormatter TIME_FMT = DateTimeFormatter.ofPattern("HH:mm:ss");

    private IncidenciasFrame frame;
    private final Map<String, String> estados = new HashMap<>();

    void init(String titulo) {
        init(titulo, !GraphicsEnvironment.isHeadless());
    }

    void init(String titulo, boolean mostrarGui) {
        defineObsProperty("total_incidencias", 0);
        defineObsProperty("abiertas", 0);
        defineObsProperty("resueltas", 0);
        defineObsProperty("fallidas", 0);

        if (mostrarGui && !GraphicsEnvironment.isHeadless()) {
            SwingUtilities.invokeLater(() -> {
                frame = new IncidenciasFrame(titulo, this::solicitarVotacionDesdeGui);
                frame.setVisible(true);
            });
        }
    }

    @OPERATION
    void registrarIncidencia(Object idObj, Object solicitanteObj, Object tipoObj, Object detallesObj) {
        String id = String.valueOf(idObj);
        String solicitante = String.valueOf(solicitanteObj);
        String tipo = String.valueOf(tipoObj);
        String detalles = String.valueOf(detallesObj);

        if (estados.containsKey(id)) {
            failed("La incidencia " + id + " ya existe en el registro");
            return;
        }

        estados.put(id, "BUSCANDO");
        int total = incrementObs("total_incidencias", 1);
        int abiertas = incrementObs("abiertas", 1);
        int resueltas = getObsProperty("resueltas").intValue();
        int fallidas = getObsProperty("fallidas").intValue();

        String linea = formatLog(getOpUserName(),
                "Nueva incidencia [" + id + "] de " + solicitante + " | tipo=" + tipo + " | detalles=" + detalles);

        if (frame != null) {
            frame.addIncidencia(id, solicitante, tipo, detalles, "-", "BUSCANDO", "-");
            frame.updateCounters(total, abiertas, resueltas, fallidas);
            frame.appendLog(linea);
        }
    }

    @OPERATION
    void asignarIncidencia(Object idObj, Object agenteReclutadoObj) {
        String id = String.valueOf(idObj);
        String agente = String.valueOf(agenteReclutadoObj);

        if (!estados.containsKey(id)) {
            failed("Incidencia no encontrada: " + id);
            return;
        }

        estados.put(id, "ASIGNADA");
        String linea = formatLog(getOpUserName(),
                "Incidencia [" + id + "] asignada (reclutado=" + agente + ")");

        if (frame != null) {
            frame.updateIncidencia(id, agente, "ASIGNADA", "En curso");
            frame.appendLog(linea);
        }
    }

    @OPERATION
    void cerrarIncidencia(Object idObj, Object resultadoObj) {
        String id = String.valueOf(idObj);
        String resultado = String.valueOf(resultadoObj);

        if (!estados.containsKey(id)) {
            failed("Incidencia no encontrada: " + id);
            return;
        }

        String estadoPrevio = estados.get(id);
        estados.put(id, "RESUELTA");

        int total = getObsProperty("total_incidencias").intValue();
        int abiertas = getObsProperty("abiertas").intValue();
        if (!"RESUELTA".equals(estadoPrevio) && !"FALLIDA".equals(estadoPrevio) && abiertas > 0) {
            abiertas = incrementObs("abiertas", -1);
        }
        int resueltas = incrementObs("resueltas", 1);
        int fallidas = getObsProperty("fallidas").intValue();

        String linea = formatLog(getOpUserName(),
                "Incidencia [" + id + "] RESUELTA | resultado=" + resultado);

        if (frame != null) {
            frame.updateIncidencia(id, null, "RESUELTA", resultado);
            frame.updateCounters(total, abiertas, resueltas, fallidas);
            frame.appendLog(linea);
        }
    }

    @OPERATION
    void marcarFallida(Object idObj, Object motivoObj) {
        String id = String.valueOf(idObj);
        String motivo = String.valueOf(motivoObj);

        if (!estados.containsKey(id)) {
            failed("Incidencia no encontrada: " + id);
            return;
        }

        String estadoPrevio = estados.get(id);
        estados.put(id, "FALLIDA");

        int total = getObsProperty("total_incidencias").intValue();
        int abiertas = getObsProperty("abiertas").intValue();
        if (!"RESUELTA".equals(estadoPrevio) && !"FALLIDA".equals(estadoPrevio) && abiertas > 0) {
            abiertas = incrementObs("abiertas", -1);
        }
        int resueltas = getObsProperty("resueltas").intValue();
        int fallidas = incrementObs("fallidas", 1);

        String linea = formatLog(getOpUserName(),
                "Incidencia [" + id + "] FALLIDA | motivo=" + motivo);

        if (frame != null) {
            frame.updateIncidencia(id, null, "FALLIDA", motivo);
            frame.updateCounters(total, abiertas, resueltas, fallidas);
            frame.appendLog(linea);
        }
    }

    @OPERATION
    void logEvento(Object mensajeObj) {
        String linea = formatLog(getOpUserName(), String.valueOf(mensajeObj));
        if (frame != null) {
            frame.appendLog(linea);
        }
    }

    private void solicitarVotacionDesdeGui() {
        beginExtSession();
        signal("solicitar_votacion_catastrofe");
        endExtSession();
    }

    private int incrementObs(String name, int delta) {
        ObsProperty prop = getObsProperty(name);
        int updated = prop.intValue() + delta;
        prop.updateValue(updated);
        return updated;
    }

    private String formatLog(String agentName, String msg) {
        return "[" + LocalTime.now().format(TIME_FMT) + "] (" + agentName + ") " + msg;
    }

    static class IncidenciasFrame extends JFrame {

        private static final String[] COLUMNAS = {
            "ID", "Solicitante", "Tipo", "Detalles", "Agente Asignado", "Estado", "Resultado / Motivo"
        };

        private final DefaultTableModel tableModel;
        private final JTextArea logArea;
        private final JLabel lblTotal;
        private final JLabel lblAbiertas;
        private final JLabel lblResueltas;
        private final JLabel lblFallidas;
        private final Map<String, Integer> rowById = new HashMap<>();

        IncidenciasFrame(String titulo, Runnable onLanzarVotacion) {
            setTitle(".:: " + titulo + " (FIPA Recruiting) ::.");
            setDefaultCloseOperation(JFrame.DISPOSE_ON_CLOSE);
            setPreferredSize(new Dimension(920, 560));

            JPanel root = new JPanel(new BorderLayout(10, 10));
            root.setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));
            setContentPane(root);

            // Panel superior de contadores + boton de votacion de catastrofe
            JPanel northPanel = new JPanel(new BorderLayout(10, 8));
            JPanel statsPanel = new JPanel(new GridLayout(1, 4, 10, 0));
            lblTotal = createCounterLabel("Total: 0", new Color(45, 55, 72));
            lblAbiertas = createCounterLabel("Abiertas: 0", new Color(180, 100, 10));
            lblResueltas = createCounterLabel("Resueltas: 0", new Color(25, 125, 60));
            lblFallidas = createCounterLabel("Fallidas: 0", new Color(180, 35, 35));
            statsPanel.add(lblTotal);
            statsPanel.add(lblAbiertas);
            statsPanel.add(lblResueltas);
            statsPanel.add(lblFallidas);
            northPanel.add(statsPanel, BorderLayout.CENTER);

            JButton btnCatastrofe = new JButton("Lanzar votación de catástrofe");
            btnCatastrofe.setFont(new Font(Font.SANS_SERIF, Font.BOLD, 13));
            btnCatastrofe.setFocusPainted(false);
            btnCatastrofe.addActionListener(e -> {
                if (onLanzarVotacion != null) {
                    onLanzarVotacion.run();
                }
            });
            northPanel.add(btnCatastrofe, BorderLayout.EAST);
            root.add(northPanel, BorderLayout.NORTH);

            // Tabla de incidencias
            tableModel = new DefaultTableModel(COLUMNAS, 0) {
                @Override
                public boolean isCellEditable(int row, int column) {
                    return false;
                }
            };
            JTable table = new JTable(tableModel);
            table.setRowHeight(24);
            table.getColumnModel().getColumn(5).setCellRenderer(new EstadoCellRenderer());
            JScrollPane tableScroll = new JScrollPane(table);
            tableScroll.setBorder(BorderFactory.createTitledBorder("Incidencias registradas"));

            // Consola de eventos FIPA Recruiting
            logArea = new JTextArea(10, 60);
            logArea.setEditable(false);
            logArea.setFont(new Font(Font.MONOSPACED, Font.PLAIN, 12));
            JScrollPane logScroll = new JScrollPane(logArea);
            logScroll.setBorder(BorderFactory.createTitledBorder("Traza del protocolo FIPA Recruiting"));

            JSplitPane splitPane = new JSplitPane(JSplitPane.VERTICAL_SPLIT, tableScroll, logScroll);
            splitPane.setResizeWeight(0.6);
            root.add(splitPane, BorderLayout.CENTER);

            pack();
            setLocationRelativeTo(null);
        }

        private JLabel createCounterLabel(String text, Color fg) {
            JLabel lbl = new JLabel(text, SwingConstants.CENTER);
            lbl.setOpaque(true);
            lbl.setBackground(new Color(245, 247, 250));
            lbl.setForeground(fg);
            lbl.setFont(new Font(Font.SANS_SERIF, Font.BOLD, 14));
            lbl.setBorder(BorderFactory.createCompoundBorder(
                    BorderFactory.createLineBorder(new Color(210, 215, 222)),
                    BorderFactory.createEmptyBorder(8, 10, 8, 10)));
            return lbl;
        }

        void addIncidencia(String id, String solicitante, String tipo, String detalles,
                           String agente, String estado, String resultado) {
            SwingUtilities.invokeLater(() -> {
                int rowIndex = tableModel.getRowCount();
                tableModel.addRow(new Object[] { id, solicitante, tipo, detalles, agente, estado, resultado });
                rowById.put(id, rowIndex);
            });
        }

        void updateIncidencia(String id, String agente, String estado, String resultado) {
            SwingUtilities.invokeLater(() -> {
                Integer row = rowById.get(id);
                if (row == null) {
                    return;
                }
                if (agente != null) {
                    tableModel.setValueAt(agente, row, 4);
                }
                if (estado != null) {
                    tableModel.setValueAt(estado, row, 5);
                }
                if (resultado != null) {
                    tableModel.setValueAt(resultado, row, 6);
                }
            });
        }

        void updateCounters(int total, int abiertas, int resueltas, int fallidas) {
            SwingUtilities.invokeLater(() -> {
                lblTotal.setText("Total: " + total);
                lblAbiertas.setText("Abiertas: " + abiertas);
                lblResueltas.setText("Resueltas: " + resueltas);
                lblFallidas.setText("Fallidas: " + fallidas);
            });
        }

        void appendLog(String line) {
            SwingUtilities.invokeLater(() -> {
                logArea.append(line + "\n");
                logArea.setCaretPosition(logArea.getDocument().getLength());
            });
        }

        static class EstadoCellRenderer extends DefaultTableCellRenderer {
            @Override
            public Component getTableCellRendererComponent(JTable table, Object value,
                    boolean isSelected, boolean hasFocus, int row, int column) {
                Component c = super.getTableCellRendererComponent(table, value, isSelected, hasFocus, row, column);
                setHorizontalAlignment(SwingConstants.CENTER);
                if (!isSelected && value != null) {
                    String estado = value.toString();
                    switch (estado) {
                        case "BUSCANDO":
                            c.setBackground(new Color(225, 240, 255));
                            c.setForeground(new Color(20, 80, 160));
                            break;
                        case "ASIGNADA":
                            c.setBackground(new Color(255, 243, 214));
                            c.setForeground(new Color(160, 90, 0));
                            break;
                        case "RESUELTA":
                            c.setBackground(new Color(220, 247, 228));
                            c.setForeground(new Color(20, 115, 50));
                            break;
                        case "FALLIDA":
                            c.setBackground(new Color(253, 226, 226));
                            c.setForeground(new Color(165, 25, 25));
                            break;
                        default:
                            c.setBackground(Color.WHITE);
                            c.setForeground(Color.BLACK);
                            break;
                    }
                }
                return c;
            }
        }
    }
}
