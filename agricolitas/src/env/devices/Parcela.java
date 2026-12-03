package devices;

import cartago.ARTIFACT_INFO;
import cartago.Artifact;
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

  public void init(String id, double area) {
    this.id = id;
    defineObsProperty("id", id);
    defineObsProperty("area", area);          // m2
    defineObsProperty("regado", false);
    defineObsProperty("arable", true);        // suelo preparado (arado)
    defineObsProperty("cosechable", false);   // cultivo listo para cosechar
    defineObsProperty("cultivable", true);    // el terreno admite cultivo
    defineObsProperty("cultivo", "ninguno");
  }

  @OPERATION
  public void arar() {
    getObsProperty("arable").updateValue(true);
  }

  @OPERATION
  public void sembrar(String cultivo) {
    if (!getObsProperty("cultivable").booleanValue()) { failed("La parcela no es cultivable"); return; }
    if (!getObsProperty("arable").booleanValue()) { failed("La parcela no esta arada"); return; }
    if (!getObsProperty("cultivo").stringValue().equals("ninguno")) { failed("La parcela ya tiene cultivo"); return; }
    getObsProperty("cultivo").updateValue(cultivo);
    getObsProperty("cosechable").updateValue(false);
  }

  @OPERATION
  public void marcarCosechable() {
    if (getObsProperty("cultivo").stringValue().equals("ninguno")) { failed("No hay cultivo"); return; }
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