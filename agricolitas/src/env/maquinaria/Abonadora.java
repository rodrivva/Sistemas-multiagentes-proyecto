package maquinaria;

public class Abonadora extends Maquinaria {
  public void init(double cv, int numMaquinas, double kmMantenimiento) {
    iniciar("abonadora", cv, numMaquinas, (float) kmMantenimiento);
  }
}

