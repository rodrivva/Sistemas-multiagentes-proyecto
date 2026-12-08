package maquinaria;

import cartago.Artifact;
import cartago.LINK;
import cartago.OPERATION;

public abstract class Maquinaria extends Artifact {

  // kmMantenimiento: cada cuantos km necesita mantenimiento
  protected void iniciar(String tipo, double cv, int numMaquinas, float kmMantenimiento) {
    defineObsProperty("tipo", tipo);
    defineObsProperty("cv", cv);
    defineObsProperty("num_maquinas", numMaquinas);
    defineObsProperty("disponibles", numMaquinas);
    defineObsProperty("km_recorridos", 0.0);
    defineObsProperty("km_mantenimiento", kmMantenimiento);
    defineObsProperty("status", "operativa");   // operativa / mantenimiento
  }

  @OPERATION
  public void reservar() {
    reservar(1);
  }

  @OPERATION
  public void reservar(int cantidad) {
    int d = getObsProperty("disponibles").intValue();
    if (getObsProperty("status").stringValue().equals("mantenimiento")) {
      failed("La maquinaria requiere mantenimiento");
      return;
    }
    if (cantidad <= 0 || cantidad > d) {
      failed("Cantidad de maquinaria no disponible");
      return;
    }
    getObsProperty("disponibles").updateValue(d - cantidad);
  }

  @OPERATION
  public void liberar() {
    liberar(1);
  }

  @OPERATION
  public void liberar(int cantidad) {
    int d = getObsProperty("disponibles").intValue();
    int total = getObsProperty("num_maquinas").intValue();
    if (cantidad > 0 && cantidad <= total - d) {
      getObsProperty("disponibles").updateValue(d + cantidad);
    }
  }

  @OPERATION
  public void recorrer(double km) {
    double total = getObsProperty("km_recorridos").doubleValue() + km;
    getObsProperty("km_recorridos").updateValue(total);
    if (total >= getObsProperty("km_mantenimiento").doubleValue()) {
      getObsProperty("status").updateValue("mantenimiento");
      log("Se necesita mantenimiento tras " + total + " km");
    }
  }

  @OPERATION
  public void hacerMantenimiento() {
    getObsProperty("km_recorridos").updateValue(0.0);
    getObsProperty("status").updateValue("operativa");
  }

  @LINK
  public void provocarAveria() {
    getObsProperty("status").updateValue("mantenimiento");
    log("Averia provocada por catastrofe: la maquinaria requiere mantenimiento");
  }
}