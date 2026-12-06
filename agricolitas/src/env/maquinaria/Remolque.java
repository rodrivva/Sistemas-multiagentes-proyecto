package maquinaria;

public class Remolque extends Maquinaria {
  public void init(double cv, int numMaquinas, double kmMantenimiento) {
    iniciar("remolque", cv, numMaquinas, (float) kmMantenimiento);
  }
}