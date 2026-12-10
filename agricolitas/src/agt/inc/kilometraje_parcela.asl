// Hecho por Chema: comprobar los factores antes de aceptar la reserva.
factores_lote_validos([]).
factores_lote_validos([recurso(T,_)|Resto]) :-
    (T::cantidad(_) | factor_km_m2(T,_)) & factores_lote_validos(Resto).

// Hecho por Chema: el lote original fija el reparto incluso al reintentar
// una devolución parcial. Con área cero sólo se deshace la reserva.
+!devolver_maquinas(Id, Lote, Area)
    <- for (unidad_reservada_ns(Id, Tipo, Ns, Tomar)) {
           if (Area > 0 & not recorrido_anotado(Id,Ns)) {
               ?km_por_parcela(Tipo, Area, Km);
               .member(recurso(Tipo,TotalUnidades), Lote);
               KmArtefacto = Km * Tomar / TotalUnidades;
               Ns::recorrer(KmArtefacto);
               +recorrido_anotado(Id,Ns)
           }
           Ns::liberar(Tomar);
           -unidad_reservada_ns(Id, Tipo, Ns, Tomar);
           -recorrido_anotado(Id,Ns)
       }.
