package maquinaria;

public class Tractor extends Maquinaria {
  public void init(double cv, int numMaquinas, double kmMantenimiento) {
    iniciar("tractor", cv, numMaquinas, (float) kmMantenimiento);
  }
}

