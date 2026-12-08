package maquinaria;

public class Arado extends Maquinaria {
  // Hecho por Chema: los decimales del despliegue JaCaMo llegan como double.
  public void init(double cv, int numMaquinas, double kmMantenimiento) {
    iniciar("arado", cv, numMaquinas, (float) kmMantenimiento);
  }
}
