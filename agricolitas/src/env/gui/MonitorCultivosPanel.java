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
    private final Filas parcelas = new Filas("Parcela", "Cultivo actual", "Madurez", "Estado", "Última producción");
    private final Filas solicitudes = new Filas("Solicitud", "Parcela", "Cultivo", "Estado", "Requisitos", "Asignados", "Motivo");
    private final JTextArea actividad = new JTextArea(8, 80);

    public MonitorCultivosPanel() {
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
        setContentPane(contenido);
        setPreferredSize(new Dimension(990, 650));
        pack();
        setLocationByPlatform(true);
    }

    void mostrarParcela(String clave, Object[] datos) {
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
