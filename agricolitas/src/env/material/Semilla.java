package material;

public class Semilla extends Material {
  public void init(int cantidad, boolean peligroso) {
    iniciar("semilla", cantidad, peligroso);
  }

  // Hecho por Chema: el despliegue JaCaMo transmite el booleano como cadena,
  // igual que en Azada. Se mantiene la entrada booleana para los demás usos.
  public void init(int cantidad, String peligroso) {
    iniciar("semilla", cantidad, Boolean.parseBoolean(peligroso));
  }
}