package gui;

import cartago.Artifact;
import cartago.OPERATION;
import java.awt.BorderLayout;
import java.awt.GraphicsEnvironment;
import java.awt.GridLayout;
import javax.swing.*;

/** Monitor ambiental de una parcela, actualizado por el supervisor. */
public class ConstantesAmbientales extends Artifact {
    private final String[] campos = {"status","temperatura","presion","viento","lluvia","humedad","humedad_suelo"};
    private final String[] etiquetas = {"Estación","Temperatura","Presión","Viento","Lluvia","Humedad del aire","Humedad del suelo"};
    private final String[] unidades = {""," °C"," hPa"," km/h"," mm"," %"," %"};
    private final JLabel[] valores = new JLabel[campos.length];
    private JTextArea actividad;
    private long sesion = -1;
    private int eventos;

    public void init(String nombre, String id) {
        for (String campo : campos) defineObsProperty(campo, "Sin dato");
        if (GraphicsEnvironment.isHeadless()) return;
        SwingUtilities.invokeLater(() -> {
            JFrame ventana = new JFrame("monitor " + nombre);
            ventana.setDefaultCloseOperation(JFrame.DISPOSE_ON_CLOSE);
            JPanel panel = new JPanel(new GridLayout(0,1));
            panel.add(new JLabel("Parcela " + id));
            for (int i = 0; i < campos.length; i++) {
                valores[i] = new JLabel(etiquetas[i] + ": Sin dato");
                panel.add(valores[i]);
            }
            actividad = new JTextArea(5,35);
            actividad.setEditable(false);
            ventana.add(panel, BorderLayout.NORTH);
            ventana.add(new JScrollPane(actividad));
            ventana.pack();
            ventana.setLocationByPlatform(true);
            ventana.setVisible(true);
        });
    }

    private void mostrar(int i, Object valor) {
        if (valor.equals(getObsProperty(campos[i]).getValue())) return;
        getObsProperty(campos[i]).updateValue(valor);
        if (!GraphicsEnvironment.isHeadless()) SwingUtilities.invokeLater(() ->
            valores[i].setText(etiquetas[i] + ": " + valor + (valor instanceof Number ? unidades[i] : "")));
    }

    @OPERATION public void estado(long actual, String estado) {
        if (actual != sesion) {
            sesion = actual;
            for (int i = 1; i < campos.length; i++) mostrar(i, "Sin dato");
        }
        mostrar(0,estado);
    }

    @OPERATION public void clima(double t,double p,double v,double l,double h) {
        double[] datos = {t,p,v,l,h};
        for (int i = 0; i < datos.length; i++) mostrar(i+1,datos[i]);
    }

    @OPERATION public void suelo(double humedad) { mostrar(6,humedad); }

    @OPERATION public void updateLogs(String mensaje) {
        String linea = ++eventos + ". " + mensaje + System.lineSeparator();
        if (!GraphicsEnvironment.isHeadless()) SwingUtilities.invokeLater(() -> actividad.append(linea));
    }
}
