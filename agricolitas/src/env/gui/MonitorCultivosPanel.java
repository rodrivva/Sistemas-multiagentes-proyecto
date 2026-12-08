package gui;

import java.awt.BorderLayout;
import java.awt.Component;
import java.awt.Dimension;
import java.util.HashMap;
import java.util.Map;
import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import javax.swing.table.TableCellRenderer;

/** Ventana de consulta. Todos sus métodos se ejecutan en el hilo de eventos de Swing. */
public class MonitorCultivosPanel extends JFrame {
    private final Filas parcelas = new Filas("Parcela", "Cultivo actual", "Madurez", "Estado", "Última producción", "Riego");
    private final Filas solicitudes = new Filas("Solicitud", "Parcela", "Cultivo", "Estado", "Requisitos", "Asignados", "Motivo");
    private final JTextArea actividad = new JTextArea(8, 80);

    interface Alta {
        void enviar(String clave, String id, double area, String tipo, double caudal, String horario);
    }

    private final Map<String, java.util.function.BiConsumer<String,Boolean>> formularios = new HashMap<>();
    private final java.util.Set<String> ids = new java.util.HashSet<>(java.util.Arrays.asList("p1","p2"));

    MonitorCultivosPanel(Alta alta) {
        super("Monitor de cultivos");
        setDefaultCloseOperation(DISPOSE_ON_CLOSE);
        JTable tablaParcelas = new JTable(parcelas);
        tablaParcelas.setRowHeight(25);
        tablaParcelas.getColumnModel().getColumn(2).setCellRenderer(new BarraMadurez());
        actividad.setEditable(false);
        actividad.setLineWrap(true);
        actividad.setWrapStyleWord(true);

        JSplitPane tablas = dividir(seccion("Parcelas", tablaParcelas),
                seccion("Solicitudes de recolección", new JTable(solicitudes)), 0.45);
        JPanel contenido = new JPanel(new BorderLayout());
        contenido.setBorder(BorderFactory.createEmptyBorder(8, 8, 8, 8));
        contenido.add(dividir(tablas, seccion("Registro de actividad", actividad), 0.68));
        JButton nueva = new JButton("Nueva parcela");
        nueva.addActionListener(e -> abrirFormulario(alta));
        contenido.add(nueva, BorderLayout.NORTH);
        setContentPane(contenido);
        setPreferredSize(new Dimension(990, 650));
        pack();
        setLocationByPlatform(true);
    }

    private void abrirFormulario(Alta alta) {
        JDialog dialogo = new JDialog(this, "Nueva parcela", false);
        dialogo.setDefaultCloseOperation(DISPOSE_ON_CLOSE);
        JPanel campos = new JPanel(new java.awt.GridLayout(0, 2, 6, 6));
        int n = 3;
        while (ids.contains("p" + n)) n++;
        JTextField id = new JTextField("p" + n), area = new JTextField("5000");
        JTextField caudal = new JTextField("30"), horario = new JTextField("06:00-08:00");
        JComboBox<String> tipo = new JComboBox<>(new String[]{"aspersion","goteo"});
        String[] etiquetas = {"Identificador", "Superficie (m²)", "Tipo de riego", "Caudal (l/min)", "Horario"};
        Component[] entradas = {id, area, tipo, caudal, horario};
        for (int i = 0; i < entradas.length; i++) {
            campos.add(new JLabel(etiquetas[i]));
            campos.add(entradas[i]);
        }
        JButton crear = new JButton("Crear"), cancelar = new JButton("Cancelar");
        campos.add(crear);
        campos.add(cancelar);
        JLabel estado = new JLabel(" ");
        String clave = java.util.UUID.randomUUID().toString();
        crear.addActionListener(e -> {
            try {
                double superficie = Double.parseDouble(area.getText().replace(',', '.'));
                double flujo = Double.parseDouble(caudal.getText().replace(',', '.'));
                crear.setEnabled(false);
                estado.setText("Preparando parcela…");
                formularios.put(clave, (mensaje, correcto) -> {
                    if (correcto) dialogo.dispose();
                    else { estado.setText(mensaje); crear.setEnabled(true); dialogo.pack(); }
                });
                alta.enviar(clave, id.getText(), superficie, (String) tipo.getSelectedItem(), flujo, horario.getText());
            } catch (NumberFormatException ex) { estado.setText("Introduce una superficie y un caudal numéricos."); dialogo.pack(); }
        });
        cancelar.addActionListener(e -> dialogo.dispose());
        dialogo.add(campos);
        dialogo.add(estado, BorderLayout.SOUTH);
        dialogo.pack();
        dialogo.setLocationRelativeTo(this);
        dialogo.setVisible(true);
    }

    void resultado(String clave, String mensaje, boolean correcto) {
        anadirEvento(mensaje);
        var formulario = formularios.remove(clave);
        if (formulario != null) formulario.accept(mensaje, correcto);
    }

    void mostrarParcela(String clave, Object[] datos) {
        ids.add((String) datos[0]);
        parcelas.actualizar(clave, datos);
    }

    void mostrarSolicitud(Object[] datos) {
        solicitudes.actualizar((String) datos[0], datos);
    }

    void anadirEvento(String linea) {
        actividad.append(linea + System.lineSeparator());
        actividad.setCaretPosition(actividad.getDocument().getLength());
    }

    private static JScrollPane seccion(String nombre, Component contenido) {
        JScrollPane panel = new JScrollPane(contenido);
        panel.setBorder(BorderFactory.createTitledBorder(nombre));
        return panel;
    }

    private static JSplitPane dividir(Component arriba, Component abajo, double proporcion) {
        JSplitPane panel = new JSplitPane(JSplitPane.VERTICAL_SPLIT, arriba, abajo);
        panel.setResizeWeight(proporcion);
        return panel;
    }

    private static class Filas extends DefaultTableModel {
        private final Map<String, Integer> indices = new HashMap<>();

        Filas(String... columnas) {
            super(columnas, 0);
        }

        void actualizar(String clave, Object[] datos) {
            Integer fila = indices.get(clave);
            if (fila == null) {
                indices.put(clave, getRowCount());
                addRow(datos);
            } else {
                for (int i = 0; i < datos.length; i++) setValueAt(datos[i], fila, i);
            }
        }

        @Override
        public boolean isCellEditable(int fila, int columna) {
            return false;
        }
    }

    private static class BarraMadurez extends JProgressBar implements TableCellRenderer {
        BarraMadurez() {
            super(0, 100);
            setStringPainted(true);
        }

        @Override
        public Component getTableCellRendererComponent(JTable tabla, Object valor, boolean seleccion,
                                                       boolean foco, int fila, int columna) {
            setValue(((Number) valor).intValue());
            setString(valor + " %");
            return this;
        }
    }
}
