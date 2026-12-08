package gui;

import cartago.INTERNAL_OPERATION;
import cartago.OPERATION;
import cartago.ObsProperty;
import java.awt.GraphicsEnvironment;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.Arrays;
import javax.swing.SwingUtilities;

/** Estado del monitor. Las operaciones también funcionan en un MAS sin pantalla. */
public class MonitorCultivos extends RegistroParcelas {
    private static final DateTimeFormatter HORA = DateTimeFormatter.ofPattern("HH:mm:ss");
    private boolean conVentana;
    private MonitorCultivosPanel ventana; // Acceso exclusivo desde el hilo de Swing.

    public void init() {
        init(true);
    }

    public void init(boolean mostrarVentana) {
        inicializarRegistro();
        conVentana = mostrarVentana && !GraphicsEnvironment.isHeadless();
        if (conVentana) {
            SwingUtilities.invokeLater(() -> {
                ventana = new MonitorCultivosPanel(this::enviarFormulario);
                ventana.setVisible(true);
            });
        }
    }

    private void enviarFormulario(String clave, String id, double area, String tipo, double caudal, String horario) {
        java.util.concurrent.CompletableFuture.runAsync(() -> {
            beginExtSession();
            try { execInternalOp("procesarFormulario", clave, id, area, tipo, caudal, horario); }
            finally { endExtSession(); }
        });
    }

    @INTERNAL_OPERATION void procesarFormulario(String clave, String id, double area, String tipo,
                                                double caudal, String horario) {
        solicitarAlta(clave, id, area, tipo, caudal, horario);
    }

    @Override protected void resultado(String clave, String id, String error) {
        String mensaje = id + " · " + (error == null ? "Parcela disponible" : error);
        log(mensaje);
        if (conVentana) SwingUtilities.invokeLater(() -> ventana.resultado(clave, mensaje, error == null));
    }

    @OPERATION
    public void registrarParcela(String parcela, String idVisible, String cultivo, int madurez,
                                 String estado, String produccion) {
        validarMadurez(madurez);
        ObsProperty fila = getObsPropertyByTemplate("parcela_monitor", parcela, null, null, null, null, null, null);
        if (fila == null) {
            fila = defineObsProperty("parcela_monitor", parcela, idVisible, cultivo, madurez, estado, produccion, "Sin dato");
            registrarEvento(idVisible, "Parcela registrada");
        } else {
            fila.updateValues(parcela, idVisible, cultivo, madurez, estado, produccion, fila.stringValue(6));
        }
        publicarParcela(fila);
    }

    @OPERATION
    public void actualizarMadurez(String parcela, int porcentaje) {
        validarMadurez(porcentaje);
        ObsProperty fila = parcelaRegistrada(parcela);
        if (fila.intValue(3) == porcentaje) return;
        fila.updateValue(3, porcentaje);
        publicarParcela(fila);
    }

    @OPERATION
    public void actualizarEstado(String parcela, String cultivo, String estado, String produccion) {
        ObsProperty fila = parcelaRegistrada(parcela);
        boolean cambiaEstado = !estado.equals(fila.stringValue(4)) || !cultivo.equals(fila.stringValue(2));
        if (!cambiaEstado && produccion.equals(fila.stringValue(5))) return;
        if (cambiaEstado) {
            registrarEvento(fila.stringValue(1), estado + " · " + (estado.equals("Cosechada") ? produccion : cultivo));
        }
        fila.updateValues(parcela, fila.stringValue(1), cultivo, fila.intValue(3), estado, produccion, fila.stringValue(6));
        publicarParcela(fila);
    }

    @OPERATION
    public void actualizarRiego(String parcela, boolean activo) {
        ObsProperty fila = parcelaRegistrada(parcela);
        String estado = activo ? "Encendido" : "Apagado";
        if (estado.equals(fila.stringValue(6))) return;
        fila.updateValue(6, estado);
        registrarEvento(fila.stringValue(1), "Riego " + estado);
        publicarParcela(fila);
    }

    @OPERATION
    public void registrarSolicitud(String id, String parcela, String cultivo, String requisitos) {
        if (buscarSolicitud(id) != null) return;
        ObsProperty filaParcela = getObsPropertyByTemplate("parcela_monitor", parcela, null, null, null, null, null, null);
        String visible = filaParcela == null ? parcela : filaParcela.stringValue(1);
        publicarSolicitud(defineObsProperty("solicitud_monitor", id, visible, cultivo,
                "Pendiente", requisitos, "—", "—"));
    }

    @OPERATION
    public void actualizarSolicitud(String id, String estado, String motivo) {
        ObsProperty fila = solicitudRegistrada(id);
        fila.updateValue(3, estado);
        fila.updateValue(6, motivo);
        publicarSolicitud(fila);
    }

    @OPERATION
    public void registrarRecursos(String id, String asignados) {
        ObsProperty fila = solicitudRegistrada(id);
        fila.updateValue(5, asignados);
        publicarSolicitud(fila);
    }

    @OPERATION
    public void registrarEvento(String referencia, String mensaje) {
        String linea = HORA.format(LocalTime.now()) + "  " + getCurrentOpAgentId().getAgentName()
                + "  [" + referencia + "]  " + mensaje;
        log(linea);
        if (conVentana) SwingUtilities.invokeLater(() -> ventana.anadirEvento(linea));
    }

    private void validarMadurez(int valor) {
        if (valor < 0 || valor > 100) failed("La madurez debe estar entre 0 y 100");
    }

    private ObsProperty parcelaRegistrada(String clave) {
        ObsProperty fila = getObsPropertyByTemplate("parcela_monitor", clave, null, null, null, null, null, null);
        if (fila == null) failed("Parcela desconocida: " + clave);
        return fila;
    }

    private ObsProperty buscarSolicitud(String id) {
        return getObsPropertyByTemplate("solicitud_monitor", id, null, null, null, null, null, null);
    }

    private ObsProperty solicitudRegistrada(String id) {
        ObsProperty fila = buscarSolicitud(id);
        if (fila == null) failed("Solicitud desconocida: " + id);
        return fila;
    }

    private void publicarParcela(ObsProperty fila) {
        if (conVentana) {
            String clave = fila.stringValue(0);
            Object[] datos = Arrays.copyOfRange(fila.getValues(), 1, 7);
            SwingUtilities.invokeLater(() -> ventana.mostrarParcela(clave, datos));
        }
    }

    private void publicarSolicitud(ObsProperty fila) {
        if (conVentana) {
            Object[] datos = fila.getValues().clone();
            SwingUtilities.invokeLater(() -> ventana.mostrarSolicitud(datos));
        }
    }
}
