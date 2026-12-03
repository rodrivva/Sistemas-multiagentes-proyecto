package devices;

import cartago.ARTIFACT_INFO;
import cartago.Artifact;
import cartago.INTERNAL_OPERATION;
import cartago.OPERATION;
import cartago.OUTPORT;
import cartago.OperationException;

/**
 * Parcela de cultivo. Se comunica con su SistemaRiego mediante
 * el outport "riego-port" (hay que enlazarlos con linkArtifacts).
 */
@ARTIFACT_INFO(
  outports = {
    @OUTPORT(name = "riego-port")
  }
)

public class Parcela extends Artifact {
  private String id;
  private long ciclo;
  private boolean creciendo;
  private long ultimaActualizacion;
  private double tiempoFavorableMs;
  private int duracionMs;
  private double rendimiento;
  private String unidad;

  public void init(String id, double area) {
    this.id = id;
    defineObsProperty("id", id);
    defineObsProperty("area", area);          // m2
    defineObsProperty("regado", false);
    defineObsProperty("arable", true);        // suelo preparado (arado)
    defineObsProperty("cosechable", false);   // cultivo listo para cosechar
    defineObsProperty("cultivable", true);    // el terreno admite cultivo
    defineObsProperty("cultivo", "ninguno");
    defineObsProperty("madurez", 0);
    defineObsProperty("estado_cultivo", "Sin sembrar");
    defineObsProperty("ultima_cosecha", "ninguno", 0.0, "");
  }

  @OPERATION
  public void arar() {
    getObsProperty("arable").updateValue(true);
  }

  @OPERATION
  public void sembrar(String cultivo) {
    if (cultivo == null || cultivo.trim().isEmpty() || cultivo.equals("ninguno")) { failed("Cultivo no válido"); return; }
    if (!getObsProperty("cultivable").booleanValue()) { failed("La parcela no es cultivable"); return; }
    if (!getObsProperty("arable").booleanValue()) { failed("La parcela no esta arada"); return; }
    if (!getObsProperty("cultivo").stringValue().equals("ninguno")) { failed("La parcela ya tiene cultivo"); return; }
    getObsProperty("cultivo").updateValue(cultivo);
    getObsProperty("cosechable").updateValue(false);
    ciclo++;
    creciendo = false;
    duracionMs = 0;
    tiempoFavorableMs = 0;
    getObsProperty("madurez").updateValue(0);
    getObsProperty("estado_cultivo").updateValue("En crecimiento");
  }

  // El gestor evalúa el clima y el riego con las reglas del cultivo.
  @OPERATION
  public void aplicarCondiciones(String cultivo, int tiempoMs, double cantidadPorM2,
                                 String unidadProduccion, boolean idoneas) {
    if (!cultivo.equals(getObsProperty("cultivo").stringValue()) || cultivo.equals("ninguno")
        || getObsProperty("cosechable").booleanValue()) return;
    if (tiempoMs <= 0 || !Double.isFinite(cantidadPorM2) || cantidadPorM2 < 0
        || unidadProduccion == null || unidadProduccion.trim().isEmpty()) {
      failed("Se necesita una duración positiva y un rendimiento válido con unidad");
      return;
    }
    if (duracionMs == 0) {
      duracionMs = tiempoMs;
      rendimiento = cantidadPorM2;
      unidad = unidadProduccion;
    }
    if (creciendo == idoneas) return;
    if (creciendo) avanzar();
    creciendo = idoneas;
    ciclo++; // invalida los temporizadores pendientes al pausar o reanudar
    if (creciendo) {
      ultimaActualizacion = System.nanoTime();
      execInternalOp("madurar", ciclo);
    }
  }

  @INTERNAL_OPERATION
  void madurar(long turno) {
    while (turno == ciclo && creciendo) {
      await_time(Math.max(20, Math.min(1000, duracionMs / 100)));
      if (turno == ciclo && creciendo) avanzar();
    }
  }

  private void avanzar() {
    long ahora = System.nanoTime();
    tiempoFavorableMs += (ahora - ultimaActualizacion) / 1_000_000.0;
    ultimaActualizacion = ahora;
    if (tiempoFavorableMs >= duracionMs) {
      marcarCosechable();
    } else {
      int porcentaje = (int) (100 * tiempoFavorableMs / duracionMs);
      if (getObsProperty("madurez").intValue() != porcentaje)
        getObsProperty("madurez").updateValue(porcentaje);
    }
  }

  @OPERATION
  public void marcarCosechable() {
    if (getObsProperty("cultivo").stringValue().equals("ninguno")) { failed("No hay cultivo"); return; }
    if (duracionMs == 0 || tiempoFavorableMs < duracionMs) { failed("El cultivo aún no ha madurado"); return; }
    creciendo = false;
    getObsProperty("madurez").updateValue(100);
    getObsProperty("estado_cultivo").updateValue("Cosechable");
    getObsProperty("cosechable").updateValue(true);
  }

  @OPERATION
  public void cosechar(String cultivoEsperado) {
    if (!getObsProperty("cultivo").stringValue().equals(cultivoEsperado)) {
      failed("El cultivo de la parcela ha cambiado");
      return;
    }
    cosechar();
  }

  @OPERATION
  public void cosechar() {
    if (!getObsProperty("cosechable").booleanValue()) { failed("El cultivo no es cosechable"); return; }
    getObsProperty("ultima_cosecha").updateValues(getObsProperty("cultivo").stringValue(),
        getObsProperty("area").doubleValue() * rendimiento, unidad);
    getObsProperty("estado_cultivo").updateValue("Cosechada");
    getObsProperty("madurez").updateValue(0);
    getObsProperty("cultivo").updateValue("ninguno");
    getObsProperty("cosechable").updateValue(false);
    getObsProperty("arable").updateValue(false); // hay que volver a arar
  }

  //Conectar con sistema riego (operaciones linkeadas) 

  @OPERATION
  public void regar() {
    try {
      execLinkedOp("riego-port", "activar", id);
      getObsProperty("regado").updateValue(true);
    } catch (OperationException e) {
      failed("No se pudo activar el riego: " + e.getMessage());
    }
  }

  @OPERATION
  public void finRiego() {
    try {
      execLinkedOp("riego-port", "desactivar", id);
      getObsProperty("regado").updateValue(false);
    } catch (OperationException e) {
      failed("No se pudo desactivar el riego: " + e.getMessage());
    }
  }

  @OPERATION
  public void setCaudalRiego(double caudal) {
    try {
      execLinkedOp("riego-port", "setCaudal", id, caudal);
    } catch (OperationException e) {
      failed("No se pudo cambiar el caudal: " + e.getMessage());
    }
  }

  @OPERATION
  public void setHorarioRiego(String horario) {
    try {
      execLinkedOp("riego-port", "setHorario", id, horario);
    } catch (OperationException e) {
      failed("No se pudo cambiar el horario: " + e.getMessage());
    }
  }
}
