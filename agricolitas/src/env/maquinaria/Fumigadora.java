package maquinaria;

public class Fumigadora extends Maquinaria {
  public void init(double cv, int numMaquinas, double kmMantenimiento) {
    iniciar("fumigadora", cv, numMaquinas, (float) kmMantenimiento);
  }
}