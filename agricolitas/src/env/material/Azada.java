package material;

public class Azada extends Material {
  public void init(int cantidad, boolean peligroso) {
    iniciar("azada", cantidad, peligroso);
  }

  public void init(int cantidad, String peligroso) {
    iniciar("azada", cantidad, Boolean.parseBoolean(peligroso));
  }
}

