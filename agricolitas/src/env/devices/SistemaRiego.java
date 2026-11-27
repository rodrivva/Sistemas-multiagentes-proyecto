package devices;

import cartago.Artifact;
import cartago.LINK;

/**
 * Sistema de riego asociado a UNA parcela (relacion 1 a 1).
 * Guarda las propiedades del riego; sus operaciones son linkeables
 * y se invocan desde la Parcela a traves del outport "riego-port".
 */

//Cada sistema asociado con ID a una parcela
public class SistemaRiego extends Artifact {
  private String parcelaId;

  // parcelaId: id de la parcela a la que pertenece
  // tipo: "aspersion" o "goteo" | caudal en l/min | horario p.ej. "06:00-08:00"
  public void init(String parcelaId, String tipo, double caudal, String horario) {
    if (!tipo.equals("aspersion") && !tipo.equals("goteo")) {
      failed("Tipo de riego desconocido: " + tipo);
      return;
    }
    this.parcelaId = parcelaId;
    defineObsProperty("parcela_id", parcelaId);
    defineObsProperty("tipo", tipo);
    defineObsProperty("caudal", caudal);
    defineObsProperty("horario", horario);
    defineObsProperty("status", "apagado");   // apagado / encendido
  }

  @LINK
  public void activar(String parcelaId) {
    comprobar(parcelaId);
    getObsProperty("status").updateValue("encendido");
    log("Riego encendido en la parcela " + parcelaId);
  }

  @LINK
  public void desactivar(String parcelaId) {
    comprobar(parcelaId);
    getObsProperty("status").updateValue("apagado");
    log("Riego apagado en la parcela " + parcelaId);
  }

  @LINK
  public void setCaudal(String parcelaId, double caudal) {
    comprobar(parcelaId);
    if (caudal < 0) {
      failed("El caudal no puede ser negativo");
      return;
    }
    getObsProperty("caudal").updateValue(caudal);
  }

  @LINK
  public void setHorario(String parcelaId, String horario) {
    comprobar(parcelaId);
    getObsProperty("horario").updateValue(horario);
  }

  // Solo la parcela asociada puede usar este sistema de riego
  private void comprobar(String parcelaId) {
    if (!this.parcelaId.equals(parcelaId)) {
      failed("Este sistema de riego pertenece a la parcela " + this.parcelaId);
    }
  }
}