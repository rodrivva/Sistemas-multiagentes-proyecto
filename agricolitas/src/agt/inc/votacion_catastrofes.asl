// Modulo reutilizable: participacion en el esquema MOISE votacion_catastrofe
// Cada agente que lo incluya debe definir:
//   +!calcular_voto_catastrofe(Ronda, Opciones, Voto)

elegir_voto([H], _, H).
elegir_voto([H, N|_], Obj, H) :- math.abs(H - Obj) <= math.abs(N - Obj).
elegir_voto([_|T], Obj, V) :- elegir_voto(T, Obj, V).

+!emitir_voto_catastrofe[scheme(S), source(self)]
    <- !esperar_votacion_abierta(10);
       ?cat::options(Opciones);
       ?cat::ronda(Ronda);
       .sort(Opciones, OpcionesOrd);
       !calcular_voto_catastrofe(Ronda, OpcionesOrd, Voto);
       .my_name(Yo);
       .print("[Catastrofes] ", Yo, " vota ", Voto, " en ronda ", Ronda, " (", S, ").");
       cat::vote(Voto).

-!emitir_voto_catastrofe[scheme(S), source(self), error_msg(Msg)]
    <- .my_name(Yo);
       .print("[Catastrofes] ", Yo, " no pudo votar en ", S, ": ", Msg).

+!esperar_votacion_abierta(_) : cat::status("open") & cat::options(_) & cat::ronda(_).
+!esperar_votacion_abierta(N) : N > 0
    <- .wait(100);
       !esperar_votacion_abierta(N - 1).
+!esperar_votacion_abierta(_).
