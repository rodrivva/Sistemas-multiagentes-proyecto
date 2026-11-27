package material;

import cartago.Artifact;
import cartago.OPERATION;

public abstract class Material extends Artifact {

  protected void iniciar(String tipo, int cantidad, boolean peligroso) {
    defineObsProperty("tipo", tipo);
    defineObsProperty("cantidad", cantidad);
    defineObsProperty("peligroso", peligroso);
  }

  @OPERATION
  public void consumir(int n) {
    int actual = getObsProperty("cantidad").intValue();
    if (n <= 0 || n > actual) {
      failed("Cantidad insuficiente");
      return;
    }
    getObsProperty("cantidad").updateValue(actual - n);
  }

  @OPERATION
  public void reponer(int n) {
    if (n <= 0) {
      failed("Cantidad invalida");
      return;
    }
    getObsProperty("cantidad").updateValue(getObsProperty("cantidad").intValue() + n);
  }
}