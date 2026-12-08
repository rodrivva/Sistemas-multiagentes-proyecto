package gui;

import cartago.*;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;

/** Registro compartido por los gestores y el monitor. */
public abstract class RegistroParcelas extends Artifact {
    private final Set<String> visibles = new HashSet<>();
    private final Map<String, ObsProperty> altas = new HashMap<>();
    private final Map<String, String> riegosPorVincular = new HashMap<>();
    private final Map<String, ObsProperty> errores = new HashMap<>();
    private int siguiente = 3;

    protected void inicializarRegistro() {
        for (int i = 1; i <= 2; i++) {
            String nombre = "parcela" + i;
            visibles.add("p" + i);
            riegosPorVincular.put(nombre, "riego" + i);
            defineObsProperty("configuracion_parcela", nombre, nombre, "riego" + i,
                    5000.0, "aspersion", 30.0, "06:00-08:00");
            altas.put(nombre, defineObsProperty("alta_parcela", nombre, nombre, "p" + i, "recursos"));
        }
    }

    private void vincularEstacion(ArtifactId parcela, ArtifactId estacion) throws CartagoException {
        CartagoEnvironment.getInstance().resolveWSP(getId().getWorkspaceId().getFullName())
            .getWorkspace().linkArtifacts(getCreatorId(), parcela, "estacion-port", estacion);
    }

    private void vincular(ArtifactId parcela, ArtifactId riego) throws CartagoException {
        CartagoEnvironment.getInstance().resolveWSP(getId().getWorkspaceId().getFullName())
            .getWorkspace().linkArtifacts(getCreatorId(), parcela, "riego-port", riego);
    }

    @OPERATION public void confirmarAlta(String clave) {
        ObsProperty alta = altas.get(clave);
        if (alta == null) failed("Solicitud de alta desconocida");
        String agente = getCurrentOpAgentId().getAgentName();
        String fase = alta.stringValue(3);
        if (fase.equals("recursos") && agente.equals("ag_recursos")) {
            String riego = riegosPorVincular.get(clave);
            if (riego != null) {
                try {
                    vincular(lookupArtifact(clave), lookupArtifact(riego));
                    String nombreEstacion = "estacion" + clave.substring("parcela".length());
                    vincularEstacion(lookupArtifact(clave), lookupArtifact(nombreEstacion));
                    defineObsProperty("estacion_parcela", alta.stringValue(2), nombreEstacion);
                    riegosPorVincular.remove(clave);
                } catch (Exception e) { failed("No se pudo asociar el riego: " + e); }
            }
            alta.updateValue(3, "cultivos");
        } else if (fase.equals("cultivos") && agente.equals("ag_cultivo")) {
            alta.updateValue(3, "lista");
            resultado(clave, alta.stringValue(2), null);
        }
    }

    @OPERATION public void solicitarAlta(String clave, String visible, double area, String tipo,
                                          double caudal, String horario) {
        ObsProperty existente = altas.get(clave);
        if (existente != null) {
            if (existente.stringValue(3).equals("lista")) resultado(clave, existente.stringValue(2), null);
            return;
        }
        String id = visible.trim();
        String error = validar(id, area, tipo, caudal, horario);
        if (error != null) {
            registrarError(clave, id, error);
            return;
        }
        visibles.add(id);
        int numero = siguiente++;
        String nombre = "parcela" + numero;
        ArtifactId riego = null, parcela = null, estacion = null;
        try {
            estacion = makeArtifact("estacion" + numero, "devices.EstacionMeteorologica", new ArtifactConfig());
            riego = makeArtifact("riego" + numero, "devices.SistemaRiego", new ArtifactConfig(id, tipo, caudal, horario));
            parcela = makeArtifact(nombre, "devices.Parcela", new ArtifactConfig(id, area));
            vincular(parcela, riego);
            vincularEstacion(parcela, estacion);
        } catch (Exception e) {
            registrarError(clave, id, "Error al preparar " + nombre + ": " + e.getMessage());
            execInternalOp("limpiarAlta", clave, id, parcela, riego, estacion);
            return;
        }
        if (errores.remove(clave) != null) removeObsPropertyByTemplate("error_alta", clave, null, null);
        defineObsProperty("configuracion_parcela", clave, nombre, "riego" + numero, area, tipo, caudal, horario);
        defineObsProperty("estacion_parcela", id, "estacion" + numero);
        altas.put(clave, defineObsProperty("alta_parcela", clave, nombre, id, "recursos"));
    }

    private String validar(String id, double area, String tipo, double caudal, String horario) {
        if (id.isEmpty()) return "Introduce un identificador.";
        if (visibles.contains(id)) return "El identificador " + id + " ya está reservado.";
        if (!Double.isFinite(area) || area <= 0) return "La superficie debe ser finita y positiva.";
        if (!Double.isFinite(caudal) || caudal <= 0) return "El caudal debe ser finito y positivo.";
        if (!("aspersion".equals(tipo) || "goteo".equals(tipo))) return "Selecciona un tipo de riego válido.";
        String hora = "(?:[01][0-9]|2[0-3]):[0-5][0-9]";
        if (!horario.matches(hora + "-" + hora)) return "Introduce el horario en formato HH:mm-HH:mm.";
        return null;
    }

    private void registrarError(String clave, String id, String mensaje) {
        ObsProperty anterior = errores.get(clave);
        if (anterior == null) errores.put(clave, defineObsProperty("error_alta", clave, id, mensaje));
        else anterior.updateValues(clave, id, mensaje);
        resultado(clave, id, mensaje);
    }

    @INTERNAL_OPERATION void limpiarAlta(String clave, String id, ArtifactId parcela, ArtifactId riego, ArtifactId estacion) {
        // Estos artefactos todavía no se han publicado para su enfoque.
        while (parcela != null || riego != null || estacion != null) {
            try {
                if (parcela != null) { dispose(parcela); parcela = null; }
                if (riego != null) { dispose(riego); riego = null; }
                if (estacion != null) { dispose(estacion); estacion = null; }
            } catch (OperationException fallo) {
                log("Limpieza pendiente para " + clave + ": " + fallo.getMessage());
                await_time(1000);
            }
        }
        visibles.remove(id);
    }

    protected abstract void resultado(String clave, String id, String error);
}
