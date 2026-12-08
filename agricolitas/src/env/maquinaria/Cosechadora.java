package maquinaria;

public class Cosechadora extends Maquinaria {
  // Hecho por Chema: Jason entrega el intervalo decimal como double.
  public void init(double cv, int numMaquinas, double kmMantenimiento) {
    iniciar("cosechadora", cv, numMaquinas, (float) kmMantenimiento);
  }
}


