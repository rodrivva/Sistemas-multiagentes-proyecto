package maquinaria;

public class Excavadora extends Maquinaria {
  public void init(double cv, int numMaquinas, double kmMantenimiento) {
    iniciar("excavadora", cv, numMaquinas, (float) kmMantenimiento);
  }
}

