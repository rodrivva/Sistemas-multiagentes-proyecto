package gui;


import java.awt.BorderLayout;
import java.awt.Font;
import java.awt.GridLayout;

import javax.swing.JFrame;
import javax.swing.JLabel;
import javax.swing.JPanel;
import javax.swing.JScrollPane;
import javax.swing.JTextArea;
import javax.swing.SwingConstants;
import javax.swing.SwingUtilities;

import cartago.Artifact;
import cartago.OPERATION;


public class ConstantesAmbientales extends Artifact{
    private JFrame frame;
    private JLabel lblStatus;
    private JLabel lblTemp;
    private JLabel lblPresion;
    private JLabel lblViento;
    private JLabel lblLluvia;
    private JLabel lblHumedad;
    private JTextArea logs;
    private JScrollPane scrollLogs;
    private static int contlogs = 0;

    void init() {
        // Inicializamos la interfaz gráfica en el hilo de eventos de Swing
        SwingUtilities.invokeLater(() -> {
            frame = new JFrame("Panel Meteorológico");
            frame.setSize(400, 400);
            frame.setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
            frame.setLayout(new BorderLayout(5, 5));

            lblStatus = new JLabel(" Estado: Activo", SwingConstants.LEFT);
            lblTemp = new JLabel(" Temperatura: -- °C", SwingConstants.LEFT);
            lblPresion = new JLabel(" Presión: -- hPa", SwingConstants.LEFT);
            lblViento = new JLabel(" Viento: -- km/h", SwingConstants.LEFT);
            lblLluvia = new JLabel(" Lluvia: -- mm", SwingConstants.LEFT);
            lblHumedad = new JLabel(" Humedad: -- %", SwingConstants.LEFT);

            logs = new JTextArea(5,40);
            logs.setEditable(false);
            scrollLogs = new JScrollPane(logs);

            // Estilo básico para legibilidad
            Font font = new Font("Arial", Font.PLAIN, 14);
            lblStatus.setFont(font);
            lblTemp.setFont(font);
            lblPresion.setFont(font);
            lblViento.setFont(font);
            lblLluvia.setFont(font);
            lblHumedad.setFont(font);

            JPanel panelEtiquetas = new JPanel(new GridLayout(6, 1, 5, 5));
            panelEtiquetas.add(lblStatus);
            panelEtiquetas.add(lblTemp);
            panelEtiquetas.add(lblPresion);
            panelEtiquetas.add(lblViento);
            panelEtiquetas.add(lblLluvia);
            panelEtiquetas.add(lblHumedad);
            
            frame.add(panelEtiquetas, BorderLayout.NORTH);
            frame.add(scrollLogs, BorderLayout.CENTER);

            frame.setLocationRelativeTo(null);
            frame.setVisible(true);
        });

        defineObsProperty("status", "activo");
        defineObsProperty("temperatura", 20.0);
        defineObsProperty("presion", 1013.0);
        defineObsProperty("viento", 10.0);
        defineObsProperty("lluvia", 0.0);
        defineObsProperty("humedad", 60.0);

    }

    @OPERATION
    public void updateWeatherData(String status, double temp, double presion, double viento, double lluvia, double humedad) {
        // Actualizamos las propiedades observables de CArtAgO
        updateObsProperty("status", status);
        updateObsProperty("temperatura", temp);
        updateObsProperty("presion", presion);
        updateObsProperty("viento", viento);
        updateObsProperty("lluvia", lluvia);
        updateObsProperty("humedad", humedad);

        // Actualizamos los componentes visuales de la interfaz gráfica de forma segura
        SwingUtilities.invokeLater(() -> {
            lblStatus.setText(" Estado: " + status);
            lblTemp.setText(" Temperatura: " + temp + " °C");
            lblPresion.setText(" Presión: " + presion + " hPa");
            lblViento.setText(" Viento: " + viento + " km/h");
            lblLluvia.setText(" Lluvia: " + lluvia + " mm");
            lblHumedad.setText(" Humedad: " + humedad + " %");
        });
    }

    @OPERATION
    public void updateLogs(String message){
        contlogs++;
        SwingUtilities.invokeLater(() -> {
            logs.append("Log num " + contlogs + ": "+ message + "\n");
        });
    }
}
