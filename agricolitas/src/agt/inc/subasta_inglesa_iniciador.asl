//1. Empezamos
+!iniciar_subasta(SubastaId, Recurso, PrecioInicial, Incremento, Timeout)
    <- .df_search("postor_subasta", Todos);
       .my_name(Yo);
       .delete(Yo, Todos, Postores);
       if (Postores == []) {
           .print("No hay postores registrados en DF para ", SubastaId);
           +subasta_finalizada(SubastaId, Recurso, ninguno, 0);
       } else {
        .print("[Subastador] Iniciando subasta ", SubastaId, " por ", Recurso," precio_inicial=", PrecioInicial, ", incremento=", Incremento,", postores=", Postores);
           +subasta_estado(SubastaId, Recurso, Incremento, Timeout, Postores, ninguno, 0);  //Guardo todos datos de subasta
                                                                                            //los 2 ultimos args guardan líder anterior y precio x si todos retiran a la vez
           subasta::iniciarSubastaGui(SubastaId, Recurso, PrecioInicial, Postores); //Se llama de RegistroSubastas.java
           for (.member(P, Postores)) {
               .send(P, inform, inicio_subasta(SubastaId, Recurso, PrecioInicial)); //Aviso a cada agente
           };
           !lanzar_ronda(SubastaId, 1, PrecioInicial, Postores);//Dispara primera ronda
    }.



//2. Se sigue
@lanzar_ronda_plan[atomic] //Lanza ronda Call For Proposal (CFP) y temporizador. El atomic para q se ejecute todo junto
+!lanzar_ronda(SubastaId, Ronda, Precio, Activos): subasta_estado(SubastaId, Recurso, _Inc, Timeout, _, _, _) //Comprueba q subasta existe
    <- .length(Activos, Esperados); //Cuenta cuantos postores hay en activos y guarda en Esperados
       .abolish(respuesta_ronda(SubastaId, Ronda, _));
       .abolish(puja_ronda(SubastaId, Ronda, _, _)); //Limpia lo que pueda haber de lo anterior
       .abolish(rechazo_ronda(SubastaId, Ronda, _, _));
       +ronda_activa(SubastaId, Ronda, Precio, Activos, Esperados); //Abre ronda
       subasta::abrirRondaGui(SubastaId, Ronda, Precio); //Se llama de RegistroSubastas.java
       .print("[Subastador] Ronda ", Ronda, SubastaId, ", Precio=", Precio,", Activos=", Activos);
       for (.member(P, Activos)) {
           .send(P, cfp, cfp_subasta(SubastaId, Ronda, Recurso, Precio)); //Envía precio a cada postor
       };
       !!vigilar_timeout_ronda(SubastaId, Ronda, Timeout). //Activa temporizador en segundo plano x si nadie dice nada

+!vigilar_timeout_ronda(SubastaId, Ronda, Timeout)
    <- .wait(Timeout);
       !intentar_cerrar_por_timeout(SubastaId, Ronda).

@timeout_vigente[atomic]
+!intentar_cerrar_por_timeout(SubastaId, Ronda): ronda_activa(SubastaId, Ronda, _, _, _) //Comprueba si sigue activa
    <- .print("[Subastador] Timeout de ", SubastaId, " en ronda ", Ronda, ". Cerrando ronda.");
        .concat("[", SubastaId, "] Timeout en ronda ", Ronda, ". Cerrando ronda.", MsgGui);
        subasta::logSubasta(MsgGui);
       !cerrar_ronda(SubastaId, Ronda, timeout). //Cierra ronda si llega

+!intentar_cerrar_por_timeout(_, _) : true <- true. //Para que termine sin fallos





//3. Se organizan pujas (propose) y retiro (refuse)
@recibir_puja[atomic]
+!kqml_received(Postor, propose, puja(SubastaId, Ronda, Precio), _MsgId): ronda_activa(SubastaId, Ronda, Precio, Activos, Esperados)
& .member(Postor, Activos)& not respuesta_ronda(SubastaId, Ronda, Postor) //Si ronda sigue activa, miembro sigue activo y todavía no ha contestado
    <- .print("[Subastador] Puja recibida de ", Postor, " en ronda ", Ronda, " Precio: ", Precio);
       +respuesta_ronda(SubastaId, Ronda, Postor); //Guarda creencia de q ya contestó
       +puja_ronda(SubastaId, Ronda, Postor, Precio); //Guarda que ya pujó
       subasta::registrarPujaGui(SubastaId, Ronda, Postor, Precio);
       !comprobar_cierre_ronda(SubastaId, Ronda, Esperados). //Comprueba todos hayan contestado

@recibir_retiro[atomic]
+!kqml_received(Postor, refuse, retiro(SubastaId, Ronda, Motivo), _MsgId): ronda_activa(SubastaId, Ronda, _Precio, Activos, Esperados)
& .member(Postor, Activos)& not respuesta_ronda(SubastaId, Ronda, Postor) //Si ronda sigue activa, miembro sigue activo y todavía no ha contestado
    <- .print("[Subasta/Subastador] Retiro de ", Postor, " en ronda ", Ronda, " Motivo:", Motivo);
       +respuesta_ronda(SubastaId, Ronda, Postor); 
       subasta::registrarRetiroGui(SubastaId, Ronda, Postor, Motivo);
       +rechazo_ronda(SubastaId, Ronda, Postor, Motivo); //Guarda q rechaza
       !comprobar_cierre_ronda(SubastaId, Ronda, Esperados).

+!kqml_received(Postor, propose, puja(SubastaId, Ronda, _), _MsgId) // Ignorar mensajes tardios si la ronda ya cerro por timeout
    <- .print("[Subastador] Puja ignorada porque ronda está cerrada): ", Postor, " Ronda", Ronda, " ", SubastaId). //X apollardao'

+!kqml_received(Postor, refuse, retiro(SubastaId, Ronda, _), _MsgId)// Ignorar mensajes tardios si la ronda ya cerro por timeout
    <- .print("[Subastador] Retiro ignorado porque ronda está cerrada:", Postor, " Ronda", Ronda, " ", SubastaId). //X apollardao'

+!comprobar_cierre_ronda(SubastaId, Ronda, Esperados) 
    <- .count(respuesta_ronda(SubastaId, Ronda, _), Recibidas); //Guarda cuantas creencias hay y las guarda
       if (Recibidas >= Esperados) { //Cuando numero creencias indicado, cierra ronda
           !cerrar_ronda(SubastaId, Ronda, completa);
       }.



//4. Resolución ronda 
@cerrar_ronda_plan[atomic]
+!cerrar_ronda(SubastaId, Ronda, MotivoCierre): ronda_activa(SubastaId, Ronda, Precio, _Activos, _Esperados)& subasta_estado(SubastaId, Recurso, Incremento, Timeout, Participantes, LiderPrevio, PrecioPrevio) //Si ronda activa y ya tiene estado
    <- -ronda_activa(SubastaId, Ronda, Precio, _Activos, _Esperados);
       .findall(P, puja_ronda(SubastaId, Ronda, P, _), Pujadores); //Recoge todos los nombres P de las creencias puja_ronda de esta subasta/ronda y los mete en la lista Pujadores
       .abolish(respuesta_ronda(SubastaId, Ronda, _));
       .abolish(puja_ronda(SubastaId, Ronda, _, _));
       .abolish(rechazo_ronda(SubastaId, Ronda, _, _));
       .length(Pujadores, NumPujas); //Guarda cuantos pujadores hay en NumPujas
       .print("[Subastador] Cierre ronda ", Ronda, "Motivo cierre:", MotivoCierre, " -> pujadores=", Pujadores);
       if (NumPujas == 0) { //Se termina con el ganador de la ronda de antes
           !finalizar_subasta(SubastaId, LiderPrevio, PrecioPrevio);
       } elif (NumPujas == 1) { //Si solo queda 1, hay ganador
           .nth(0, Pujadores, Unico); //Saca elemento de la posición 0 y trermina
           .send(Unico, accept_proposal, puja_aceptada(SubastaId, Ronda, Precio));
           !finalizar_subasta(SubastaId, Unico, Precio);
       } else {
           .nth(0, Pujadores, Lider); //Saca al primero de lista y lo mete como líder provisional
           .delete(Lider, Pujadores, Otros);
           .send(Lider, accept_proposal, puja_aceptada(SubastaId, Ronda, Precio));
           subasta::marcarLiderGui(SubastaId, Ronda, Lider, Precio);
           for (.member(O, Otros)) {
               .send(O, reject_proposal, puja_rechazada(SubastaId, Ronda, supera_otra_puja));
           };
           -subasta_estado(SubastaId, Recurso, Incremento, Timeout, Participantes, LiderPrevio, PrecioPrevio); //Actualiza estado global
           +subasta_estado(SubastaId, Recurso, Incremento, Timeout, Participantes, Lider, Precio);
           SiguienteRonda = Ronda + 1;
           NuevoPrecio = Precio + Incremento;
           !!lanzar_ronda(SubastaId, SiguienteRonda, NuevoPrecio, Pujadores); //Lanza nueva ronda don datos actualizados y con !! hace nueva intención para no bloquear plan
       }.


//5. Cierre definitivo subasta con inform a todos
+!finalizar_subasta(SubastaId, Ganador, PrecioFinal): subasta_estado(SubastaId, Recurso, _, _, Participantes, _, _)
    <- -subasta_estado(SubastaId, Recurso, _, _, Participantes, _, _);
        subasta::finalizarSubastaGui(SubastaId, Recurso, Ganador, PrecioFinal);
       .print("[Subastador] subasta", SubastaId, " finalizada, Recurso=", Recurso," Ganador=", Ganador, ", PrecioFinal=", PrecioFinal);
       for (.member(P, Participantes)) {
           .send(P, inform, resultado_subasta(SubastaId, Recurso, Ganador, PrecioFinal)); //Informa a todos
       };
       +subasta_finalizada(SubastaId, Recurso, Ganador, PrecioFinal).


