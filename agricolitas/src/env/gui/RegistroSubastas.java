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
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import javax.swing.BorderFactory;
import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JPanel;
import javax.swing.JScrollPane;
import javax.swing.JSplitPane;
import javax.swing.JTabbedPane;
import javax.swing.JTable;
import javax.swing.JTextArea;
import javax.swing.SwingConstants;
import javax.swing.SwingUtilities;
import javax.swing.table.DefaultTableCellRenderer;
import javax.swing.table.DefaultTableModel;

import cartago.Artifact;
import cartago.OPERATION;

/**
 * Artefacto CArtAgO con interfaz grafica Swing (solo visualizacion) para
 * monitorizar en tiempo real la Subasta Inglesa (FIPA English Auction).
 */
public class RegistroSubastas extends Artifact {

    private static final DateTimeFormatter TIME_FMT = DateTimeFormatter.ofPattern("HH:mm:ss"); //Hora compartida para todos, como en RegistroIncidencias.java

    private SubastasFrame frame; 
    private final List<String> postoresRegistrados = new ArrayList<>();

    void init(String titulo) { // Constructor por defecto del artefacto: solo abre la ventana si hay entorno grafico disponible (no headless)
        init(titulo, !GraphicsEnvironment.isHeadless());
    }

    void init(String titulo, boolean mostrarGui){
        defineObsProperty("subasta_actual", "-");
        defineObsProperty("recurso_actual", "-");
        defineObsProperty("ronda_actual", "0");
        defineObsProperty("precio_actual", "0");
        defineObsProperty("lider_actual", "-");
        defineObsProperty("estado_subasta", "Sin iniciar");

            
        if(mostrarGui && !GraphicsEnvironment.isHeadless()){ //Si quiero q se muestre y no no hay algo
            SwingUtilities.invokeLater(() -> {
                frame = new SubastasFrame(titulo);
                frame.setVisible(true);
            });
        }
    }

    

        @OPERATION
    void iniciarSubastaGui(Object idObj, Object recursoObj, Object precioInicialObj, Object postoresObj) {
        String id = String.valueOf(idObj); //pasa id subasta y recurso a string
        String recurso = String.valueOf(recursoObj);
        int precioInicial = toInt(precioInicialObj);
        List<String> postores = extraerPostores(postoresObj);

        postoresRegistrados.clear(); //Borra todo lo que podría haber antes
        postoresRegistrados.addAll(postores); //Mete los q hay

        getObsProperty("subasta_actual").updateValue(id);
        getObsProperty("recurso_actual").updateValue(recurso);
        getObsProperty("ronda_actual").updateValue(0);
        getObsProperty("precio_actual").updateValue(precioInicial);
        getObsProperty("lider_actual").updateValue("-");
        getObsProperty("estado_subasta").updateValue("EN CURSO"); //Mete todo a 0

        String linea = formatLog("Inicio subasta [ " + id + " ] por " + recurso+ ", precio inicial=" + precioInicial + ", postores=" + postores);

        if (frame != null) {
            frame.prepararSubasta(id, recurso, precioInicial, postores);
            frame.appendLog(linea);
        }
    }




        @OPERATION
    void abrirRondaGui(Object idObj, Object rondaObj, Object precioObj) {
        String id = String.valueOf(idObj);
        int ronda = toInt(rondaObj);
        int precio = toInt(precioObj);

        getObsProperty("ronda_actual").updateValue(ronda);
        getObsProperty("precio_actual").updateValue(precio);

        String linea = formatLog("[ " + id + " ] CFP Ronda " + ronda + ", Precio=" + precio);
        if (frame != null) {
            frame.actualizarRonda(ronda, precio);
            frame.appendLog(linea);
        }
    }

    @OPERATION
    void registrarPujaGui(Object idObj, Object rondaObj, Object postorObj, Object precioObj) {
        String id = String.valueOf(idObj);
        int ronda = toInt(rondaObj);
        String postor = String.valueOf(postorObj);
        int precio = toInt(precioObj);

        String linea = formatLog("[ " + id + " ] propuesta de " + postor + " en ronda " + ronda + " (" + precio + ")");
        if (frame != null) {
            frame.actualizarPostor(postor, String.valueOf(ronda), String.valueOf(precio), "PUJANDO");
            frame.appendLog(linea);
        }
    }

    @OPERATION
    void registrarRetiroGui(Object idObj, Object rondaObj, Object postorObj, Object motivoObj) {
        String id = String.valueOf(idObj);
        int ronda = toInt(rondaObj);
        String postor = String.valueOf(postorObj);
        String motivo = String.valueOf(motivoObj);

        String linea = formatLog("[ " + id + " ] refuse de " + postor + " en Ronda " + ronda + " (" + motivo + ")");
        if (frame != null) {
            frame.actualizarPostor(postor, String.valueOf(ronda), "-", "RETIRADO");
            frame.appendLog(linea);
        }
    }

    @OPERATION
    void marcarLiderGui(Object idObj, Object rondaObj, Object liderObj, Object precioObj) {
        String id = String.valueOf(idObj);
        int ronda = toInt(rondaObj);
        String lider = String.valueOf(liderObj);
        int precio = toInt(precioObj);

        getObsProperty("lider_actual").updateValue(lider);

        String linea = formatLog("[" + id + "] Ronda " + ronda + " -> Lider provisional: "
                + lider + " (precio=" + precio + ")");
        if (frame != null) {
            frame.actualizarLider(lider);
            frame.actualizarPostor(lider, String.valueOf(ronda), String.valueOf(precio), "LIDER");
            frame.appendLog(linea);
        }
    }

    @OPERATION
    void finalizarSubastaGui(Object idObj, Object recursoObj, Object ganadorObj, Object precioFinalObj) {
        String id = String.valueOf(idObj);
        String recurso = String.valueOf(recursoObj);
        String ganador = String.valueOf(ganadorObj);
        int precioFinal = toInt(precioFinalObj);

        boolean desierta = "ninguno".equals(ganador); //Por si no hya ganador
        String estadoFinal = desierta ? "DESIERTA" : "FINALIZADA"; //Ternaria pone estadoFinal a DESIERTA si desierta es true 

        getObsProperty("lider_actual").updateValue(ganador);
        getObsProperty("precio_actual").updateValue(precioFinal);
        getObsProperty("estado_subasta").updateValue(estadoFinal);

        String linea = formatLog("[ " + id + " ] " + estadoFinal + ", recurso=" + recurso + ", ganador=" + ganador + ", precio final=" + precioFinal);

        if (frame != null) {
            frame.finalizarSubasta(ganador, precioFinal, estadoFinal, postoresRegistrados);
            frame.appendLog(linea);
        }
    }

    @OPERATION //Para que los agentes escriban lo q necesiten
    void logSubasta(Object mensajeObj) {
        String linea = formatLog(String.valueOf(mensajeObj));
        if (frame != null) {
            frame.appendLog(linea);
        }
    }

    

    @OPERATION
    void actualizarMaquinariaGui(Object nombreObj, Object tipoObj, Object estadoObj,
                                 Object dispObj, Object totalObj, Object kmObj, Object maxKmObj) {
        String nombre = String.valueOf(nombreObj);
        String tipo = String.valueOf(tipoObj);
        String estado = String.valueOf(estadoObj);
        String disponibles = toInt(dispObj) + " / " + toInt(totalObj);
        String km = String.format("%.1f", toDouble(kmObj));
        String maxKm = String.format("%.1f", toDouble(maxKmObj));

        if (frame != null) {
            frame.actualizarMaquinaria(nombre, tipo, estado, disponibles, km, maxKm);
        }
    }

    @OPERATION
    void actualizarMaterialGui(Object nombreObj, Object tipoObj, Object cantidadObj, Object peligrosoObj) {
        String nombre = String.valueOf(nombreObj);
        String tipo = String.valueOf(tipoObj);
        String cantidad = String.valueOf(toInt(cantidadObj));
        String peligroso = String.valueOf(peligrosoObj);

        if (frame != null) {
            frame.actualizarMaterial(nombre, tipo, cantidad, peligroso);
        }
    }

    private double toDouble(Object val) {
        if (val instanceof Number) {
            return ((Number) val).doubleValue();
        }
        try {
            return Double.parseDouble(String.valueOf(val).trim());
        } catch (NumberFormatException e) {
            return 0.0;
        }
    }





    private int toInt(Object val) {
        if (val instanceof Number) {
            return ((Number) val).intValue();
        }
        try {
            return Integer.parseInt(String.valueOf(val).trim());
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    private List<String> extraerPostores(Object postoresObj) {
        List<String> lista = new ArrayList<>();
        if (postoresObj instanceof Object[]) {
            for (Object o : (Object[]) postoresObj) {
                lista.add(String.valueOf(o));
            }
        } else if (postoresObj instanceof Iterable<?>) {
            for (Object o : (Iterable<?>) postoresObj) {
                lista.add(String.valueOf(o));
            }
        } else if (postoresObj != null) {
            lista.add(String.valueOf(postoresObj));
        }
        return lista;
    }

    private String formatLog(String msg) {
        return "[ " + LocalTime.now().format(TIME_FMT) + " ] " + msg;
    }

    private static class SubastasFrame extends JFrame {

        private final JLabel lblSubasta = new JLabel("Subasta: -", SwingConstants.CENTER);
        private final JLabel lblRecurso = new JLabel("Recurso: -", SwingConstants.CENTER);
        private final JLabel lblRonda = new JLabel("Ronda: 0", SwingConstants.CENTER);
        private final JLabel lblPrecio = new JLabel("Precio: 0", SwingConstants.CENTER);
        private final JLabel lblLider = new JLabel("Lider: -", SwingConstants.CENTER);
        private final JLabel lblEstado = new JLabel("SIN INICIAR", SwingConstants.CENTER);

                private final DefaultTableModel tableModel;
        private final Map<String, Integer> rowByPostor = new HashMap<>();
        private final JTextArea logArea;

        private final DefaultTableModel maqTableModel;
        private final Map<String, Integer> rowByMaq = new HashMap<>();
        private final DefaultTableModel matTableModel;
        private final Map<String, Integer> rowByMat = new HashMap<>();

        SubastasFrame(String titulo) {
            super(titulo);
            setDefaultCloseOperation(JFrame.DISPOSE_ON_CLOSE);
            setPreferredSize(new Dimension(920, 520));
            setLayout(new BorderLayout());

            // --- Pestaña 1: Subasta Inglesa ---
            JPanel panelSubasta = new JPanel(new BorderLayout(8, 8));

            JPanel headerPanel = new JPanel(new GridLayout(1, 6, 8, 8));
            headerPanel.setBorder(BorderFactory.createEmptyBorder(8, 8, 4, 8));
            styleCard(lblSubasta, new Color(230, 238, 248));
            styleCard(lblRecurso, new Color(230, 238, 248));
            styleCard(lblRonda, new Color(240, 240, 240));
            styleCard(lblPrecio, new Color(255, 243, 205));
            styleCard(lblLider, new Color(225, 245, 232));
            styleCard(lblEstado, new Color(235, 235, 235));
            headerPanel.add(lblSubasta);
            headerPanel.add(lblRecurso);
            headerPanel.add(lblRonda);
            headerPanel.add(lblPrecio);
            headerPanel.add(lblLider);
            headerPanel.add(lblEstado);

            String[] cols = {"Postor", "Ultima Ronda", "Ultimo Precio", "Estado"};
            tableModel = new DefaultTableModel(cols, 0) {
                @Override
                public boolean isCellEditable(int row, int column) {
                    return false;
                }
            };
            JTable table = new JTable(tableModel);
            table.setRowHeight(26);
            table.getColumnModel().getColumn(3).setCellRenderer(new EstadoCellRenderer());
            JScrollPane tableScroll = new JScrollPane(table);

            logArea = new JTextArea(8, 60);
            logArea.setEditable(false);
            logArea.setFont(new Font(Font.MONOSPACED, Font.PLAIN, 12));
            JScrollPane logScroll = new JScrollPane(logArea);
            logScroll.setBorder(BorderFactory.createTitledBorder("Eventos del Protocolo FIPA English Auction"));

            JSplitPane split = new JSplitPane(JSplitPane.VERTICAL_SPLIT, tableScroll, logScroll);
            split.setResizeWeight(0.55);

            panelSubasta.add(headerPanel, BorderLayout.NORTH);
            panelSubasta.add(split, BorderLayout.CENTER);

            // --- Pestaña 2: Inventario (Maquinaria y Semillas) ---
            String[] colsMaq = {"Maquina", "Tipo", "Estado", "Disponibles", "Km recorridos", "Km mantenimiento"};
            maqTableModel = new DefaultTableModel(colsMaq, 0) {
                @Override
                public boolean isCellEditable(int row, int column) {
                    return false;
                }
            };
            JTable maqTable = new JTable(maqTableModel);
            maqTable.setRowHeight(26);
            maqTable.getColumnModel().getColumn(2).setCellRenderer(new EstadoCellRenderer());
            JScrollPane maqScroll = new JScrollPane(maqTable);
            maqScroll.setBorder(BorderFactory.createTitledBorder("Maquinaria"));

            String[] colsMat = {"Recurso", "Tipo", "Cantidad", "Peligroso"};
            matTableModel = new DefaultTableModel(colsMat, 0) {
                @Override
                public boolean isCellEditable(int row, int column) {
                    return false;
                }
            };
            JTable matTable = new JTable(matTableModel);
            matTable.setRowHeight(26);
            JScrollPane matScroll = new JScrollPane(matTable);
            matScroll.setBorder(BorderFactory.createTitledBorder("Semillas y Material"));

            JSplitPane splitInv = new JSplitPane(JSplitPane.VERTICAL_SPLIT, maqScroll, matScroll);
            splitInv.setResizeWeight(0.6);

            JTabbedPane tabs = new JTabbedPane();
            tabs.addTab("Subasta Inglesa", panelSubasta);
            tabs.addTab("Inventario (Maquinaria y Semillas)", splitInv);

            add(tabs, BorderLayout.CENTER);
            pack();
            setLocationByPlatform(true);
        }






        private void styleCard(JLabel lbl, Color bg) {
            lbl.setOpaque(true);
            lbl.setBackground(bg);
            lbl.setFont(new Font(Font.SANS_SERIF, Font.BOLD, 12));
            lbl.setBorder(BorderFactory.createCompoundBorder(
                    BorderFactory.createLineBorder(new Color(180, 180, 180)),
                    BorderFactory.createEmptyBorder(8, 6, 8, 6)));
        }

        void prepararSubasta(String id, String recurso, int precioInicial, List<String> postores) {
            SwingUtilities.invokeLater(() -> {
                lblSubasta.setText("Subasta: " + id);
                lblRecurso.setText("Recurso: " + recurso);
                lblRonda.setText("Ronda: 0");
                lblPrecio.setText("Precio: " + precioInicial);
                lblLider.setText("Lider: -");
                lblEstado.setText("EN CURSO");
                lblEstado.setBackground(new Color(204, 229, 255));

                tableModel.setRowCount(0);
                rowByPostor.clear();
                for (String p : postores) {
                    int row = tableModel.getRowCount();
                    tableModel.addRow(new Object[]{p, "-", "-", "ESPERANDO"});
                    rowByPostor.put(p, row);
                }
            });
        }

        void actualizarRonda(int ronda, int precio) {
            SwingUtilities.invokeLater(() -> {
                lblRonda.setText("Ronda: " + ronda);
                lblPrecio.setText("Precio: " + precio);
            });
        }

        void actualizarLider(String lider) {
            SwingUtilities.invokeLater(() -> lblLider.setText("Lider: " + lider));
        }

        void actualizarPostor(String postor, String ronda, String precio, String estado) {
            SwingUtilities.invokeLater(() -> {
                Integer row = rowByPostor.get(postor);
                if (row == null) {
                    row = tableModel.getRowCount();
                    tableModel.addRow(new Object[]{postor, ronda, precio, estado});
                    rowByPostor.put(postor, row);
                } else {
                    tableModel.setValueAt(ronda, row, 1);
                    if (!"-".equals(precio)) {
                        tableModel.setValueAt(precio, row, 2);
                    }
                    tableModel.setValueAt(estado, row, 3);
                }
            });
        }

        void finalizarSubasta(String ganador, int precioFinal, String estadoFinal, List<String> postores) {
            SwingUtilities.invokeLater(() -> {
                lblLider.setText("Ganador: " + ganador);
                lblPrecio.setText("Precio: " + precioFinal);
                lblEstado.setText(estadoFinal);
                lblEstado.setBackground("FINALIZADA".equals(estadoFinal)
                        ? new Color(212, 237, 218)
                        : new Color(248, 215, 218));

                for (String p : postores) {
                    Integer row = rowByPostor.get(p);
                    if (row != null) {
                        tableModel.setValueAt(p.equals(ganador) ? "GANADOR" : "PERDEDOR", row, 3);
                    }
                }
            });
        }

        void appendLog(String line) {
            SwingUtilities.invokeLater(() -> {
                logArea.append(line + "\n");
                logArea.setCaretPosition(logArea.getDocument().getLength());
            });
        }

             void actualizarMaquinaria(String nombre, String tipo, String estado,
                               String disponibles, String km, String maxKm) {
         SwingUtilities.invokeLater(() -> {
             Integer row = rowByMaq.get(nombre);
             if (row == null) {
                 row = maqTableModel.getRowCount();
                 maqTableModel.addRow(new Object[]{nombre, tipo, estado, disponibles, km, maxKm});
                 rowByMaq.put(nombre, row);
             } else {
                 maqTableModel.setValueAt(tipo, row, 1);
                 maqTableModel.setValueAt(estado, row, 2);
                 maqTableModel.setValueAt(disponibles, row, 3);
                 maqTableModel.setValueAt(km, row, 4);
                 maqTableModel.setValueAt(maxKm, row, 5);
             }
         });
     }

     void actualizarMaterial(String nombre, String tipo, String cantidad, String peligroso) {
         SwingUtilities.invokeLater(() -> {
             Integer row = rowByMat.get(nombre);
             if (row == null) {
                 row = matTableModel.getRowCount();
                 matTableModel.addRow(new Object[]{nombre, tipo, cantidad, peligroso});
                 rowByMat.put(nombre, row);
             } else {
                 matTableModel.setValueAt(tipo, row, 1);
                 matTableModel.setValueAt(cantidad, row, 2);
                 matTableModel.setValueAt(peligroso, row, 3);
             }
         });
     }

        private static class EstadoCellRenderer extends DefaultTableCellRenderer {
            @Override
            public Component getTableCellRendererComponent(JTable table, Object value, boolean isSelected,
                                                           boolean hasFocus, int row, int column) {
                Component c = super.getTableCellRendererComponent(table, value, isSelected, hasFocus, row, column);
                String estado = String.valueOf(value);
                setHorizontalAlignment(SwingConstants.CENTER);
                if (!isSelected) {
                    switch (estado) {
                        case "GANADOR":
                        case "operativa":
                            c.setBackground(new Color(212, 237, 218));
                            c.setForeground(new Color(21, 87, 36));
                            break;
                        case "LIDER":
                            c.setBackground(new Color(204, 229, 255));
                            c.setForeground(new Color(0, 64, 133));
                            break;
                        case "PUJANDO":
                            c.setBackground(new Color(255, 243, 205));
                            c.setForeground(new Color(133, 100, 4));
                            break;
                        case "RETIRADO":
                        case "PERDEDOR":
                            case "mantenimiento":
                            c.setBackground(new Color(248, 215, 218));
                            c.setForeground(new Color(114, 28, 36));
                            break;
                        default:
                            c.setBackground(Color.WHITE);
                            c.setForeground(Color.DARK_GRAY);
                            break;
                    }
                }
                return c;
            }
        }
    }
}



