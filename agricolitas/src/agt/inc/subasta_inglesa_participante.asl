// El gestor y los postores auxiliares comparten el límite de puja y los resultados.
mi_urgencia(_, _, U) :- urgencia(U).
mi_urgencia(_, _, 50) :- not urgencia(_).

//Este es el postor de la subasta. Los que tengan incluido pujaran

+!kqml_received(Subastador, inform, inicio_subasta(SubastaId, Recurso, PrecioInicial), _MsgId) //Anuncio de la subasta
    <- .print("[Postor en subasta] anuncio de ", Subastador, ": subasta", SubastaId, "por ", Recurso, " precio inicial=", PrecioInicial );
        +subasta_participando(SubastaId, Recurso, PrecioInicial).

+!kqml_received(Subastador, cfp, cfp_subasta(SubastaId, Ronda, Recurso, Precio), _MsgId): mi_urgencia(SubastaId, Recurso, MaxUrgencia) & Precio <= MaxUrgencia //cfp es Call For Proposal
                                                //Obtiene límite max agente Con esto comprueba que puede pujar y manda Propose
    <- .print("[Postor en subasta] Ronda ", Ronda, "( ", SubastaId, "): pujo ", Precio, " Máximo de mi urgencia= ", MaxUrgencia, ")");
        .send(Subastador, propose, puja(SubastaId, Ronda, Precio)).


    //Vencerá quien sepa cuándo luchar y cuándo no luchar "Sun Tzu"
+!kqml_received(Subastador, cfp, cfp_subasta(SubastaId, Ronda, Recurso, Precio), _MsgId): mi_urgencia(SubastaId, Recurso, MaxUrgencia) & Precio > MaxUrgencia //Retirarse
    <- .print("[Postor en subasta] Ronda ", Ronda, "( ", SubastaId, "): Me retiro en", Precio, " Máximo de mi urgencia= ", MaxUrgencia, ")");
        .send(Subastador, refuse, retiro(SubastaId, Ronda, supera_urgencia)).
    
+!kqml_received(Subastador, accept_proposal, puja_aceptada(SubastaId, Ronda, Precio), _MsgId) //Aceptar
    <- .print("[Postor en subasta] Ronda ", Ronda, " (", SubastaId, "): Puja de ", Precio, " aceptada por ", Subastador).

+!kqml_received(Subastador, reject_proposal, puja_rechazada(SubastaId, Ronda, Motivo), _MsgId) //Rechazar
    <- .print("[Postor en subasta] Ronda ", Ronda, " (", SubastaId, "): Puja rechazada: ", Motivo).



+!kqml_received(_Subastador, inform, resultado_subasta(SubastaId, Recurso, Ganador, PrecioFinal), _MsgId): .my_name(GanadorAgente) & GanadorAgente ==Ganador
                                                                                                                //Comprueba si dicho agente es ganador
    <- -subasta_participando(SubastaId, _, _); //Los _ para no especificar nah'
        +subasta_ganada(SubastaId, Recurso, PrecioFinal). //Quiero creencia de q participa y le hago saber q gana


+!kqml_received(_Subastador, inform, resultado_subasta(SubastaId, Recurso, Ganador, PrecioFinal), _MsgId): .my_name(GanadorAgente) & GanadorAgente \==Ganador
                                                                                                                //Comprueba si dicho agente es ganador
    <- -subasta_participando(SubastaId, _, _);
        +subasta_perdida(SubastaId, Recurso, Ganador, PrecioFinal). //Quiero creencia de q participa y le hago saber q pierde

+subasta_ganada(SubastaId, Recurso, PrecioFinal)
    <- .print("[Postor] Gané la subasta ", SubastaId, " por ", Recurso, " con urgencia ", PrecioFinal).


+subasta_perdida(SubastaId, Recurso, Ganador, PrecioFinal)
    <- .print("[Postor] PERDÍ la subasta ", SubastaId, " por ", Recurso, " ganador es ", Ganador, " precio=",PrecioFinal).
