# Ontología de Agricolitas

Abra [agricolitas_final.rdf](agricolitas_final.rdf) con **File → Open** en Protégé. [agricolitas_final.ttl](agricolitas_final.ttl) contiene el mismo grafo y sirve para revisar cambios en texto. Ambos documentos identifican la ontología mediante `urn:agricolitas:ontologia`. Las clases, las propiedades agrícolas y los individuos del dominio usan el prefijo `:` para `urn:agricolitas:ontologia#`. Puede trabajar sin descargar ontologías importadas.

## Inferencias y consultas en Protégé

En **Window → Tabs**, active **SWRLTab** y **SQWRLTab**. Las dos reglas aparecen por nombre en SWRLTab. Para probar una inferencia sobre el inventario, abra SQWRLTab, seleccione `ConsultaRiegos` y ejecute la consulta. Devuelve dos filas con `ag_cultivo`, una para `riego1` y otra para `riego2`.

| Regla SWRL | Cuerpo → conclusión |
|---|---|
| `RiegoGestionado` | `gestionaParcela(?ag, ?p) ∧ tieneRiego(?p, ?r) → gestionaRiego(?ag, ?r)` |
| `CapacidadAnteCatastrofe` | `puedeMotivar(?f, ?i) ∧ capazDeResolver(?ag, ?i) → puedeAtenderConsecuenciaDe(?ag, ?f)` |

La primera regla enlaza al gestor con el sistema de riego de la parcela que gestiona. La segunda identifica servicios aplicables a alguna consecuencia de un fenómeno. Por ejemplo, ante un meteorito, `ag_recursos` puede atender el desescombro y `ag_cultivo` el reinicio de la parcela. Para conocer una adjudicación efectiva se necesita una incidencia de ejecución y su relación `asignadaA`. [Riego](../src/agt/inc/control_riego.asl#L19) · [Respuesta ante el meteorito](../src/agt/supervisor_ambiental.asl#L173) · [Reclutamiento](../src/agt/coordinador_de_incidencias.asl#L205)

| Consulta SQWRL | Columnas | Resultado comprobado sobre el despliegue |
|---|---|---|
| `ConsultaRiegos` | Gestor, sistema de riego | 2 pares inferidos para `ag_cultivo`. |
| `ConsultaCapacidades` | Agente, tipo de catástrofe | 6 pares distintos. Ambiente aparece para sequía y plaga, Cultivos para meteorito y Recursos para meteorito, plaga y tormenta. |
| `ConsultaTractores` | Tractor, unidades disponibles al inicio, umbral de mantenimiento en km | 3 filas. Cada uno de los tres tractores comienza con 1 unidad libre y un umbral de 25 km. |

## Cómo leer el modelo

| Qué se quiere conocer | Dónde buscar en Protégé |
|---|---|
| Qué existe al desplegar el sistema | En **Individuals**, abra `explotacionAgricola` y siga `workspaceAgricola → w → contieneArtefacto`. El grupo `expl1` contiene las seis instancias de agente. |
| Cómo arranca un artefacto | Siga `lecturaInicial`. Por ejemplo, `tractor1` tiene 150 CV e intervalo de mantenimiento de 25 km. Su lectura `inicio_tractor1` registra una unidad libre, 0 km y estado `operativa`. |
| Qué puede suceder durante una ejecución | En **Classes**, consulte `SolicitudRecursos`, `Reserva`, `Labor`, `Incidencia`, `Subasta` y `Votacion`. Para los mensajes, abra los individuos de `Protocolo` y siga `definePatron`. |
| De dónde procede un dato | La anotación `fuente` apunta al archivo y línea o tramo de la implementación. Las rutas parten de `agricolitas/`. Los patrones incluyen las líneas que reconocen, envían o conservan la respuesta. |

La ontología representa la configuración y las reglas compartidas de la simulación. El inventario incluye los 23 artefactos declarados en `w`. Las asociaciones de las parcelas indican los enlaces previstos que completa el registro durante el alta. Un hecho como `preveEfecto` describe una posibilidad. Un hecho como `afectaA` requiere conocer el episodio y el artefacto afectados. Las lecturas iniciales tienen identidad propia para poder añadir lecturas posteriores sin asignar a una máquina dos valores funcionales de kilometraje en el mismo instante. [Despliegue](../agricolitas.jcm#L19) · [Registro de altas](../src/env/gui/RegistroParcelas.java#L17)

## Explotación, cultivos y ambiente

`parcela1` y `parcela2` son artefactos de 5 000 m² con identificadores visibles `p1` y `p2`. Cada una tiene su estación y su sistema de aspersión. El riego se inicializa apagado, a 30 L/min y con horario `06:00-08:00`. El formulario admite altas adicionales con estación y riego propios. Los gestores de recursos y cultivos confirman sucesivamente el alta. El supervisor crea después un monitor ambiental por parcela y activa su estación con intervalo de 5 000 ms. [JCM](../agricolitas.jcm#L70) · [Creación y enlaces](../src/env/gui/RegistroParcelas.java#L38) · [Enfoque en Jason](../src/agt/inc/enfocar_parcela.asl#L2) · [Activación](../src/agt/supervisor_ambiental.asl#L52)

| Perfil | Temperatura °C | Aire % | Suelo % | Viento máx. km/h | Lluvia máx. mm/muestra | Tiempo favorable ms | Rendimiento kg/m² |
|---|---:|---:|---:|---:|---:|---:|---:|
| Maíz | 20–32 | 55–85 | 60–85 | 35 | 30 | 120 000 | 1,00 |
| Trigo | 12–25 | 40–75 | 45–75 | 45 | 25 | 90 000 | 0,60 |
| Cebada | 10–24 | 35–70 | 35–65 | 50 | 20 | 60 000 | 0,45 |

Los tres perfiles admiten presión de 980 a 1 040 hPa, viento y lluvia desde cero e incluyen los extremos. La estación publica temperatura, presión, viento, lluvia y humedad del aire por sesión y número de muestra. La parcela calcula su propia humedad del suelo y la publica a través de la estación. El supervisor difunde los cambios y responde a consultas de suelo correlacionadas. Una sesión o respuesta obsoleta se descarta en Jason. [Perfiles y reglas](../src/agt/inc/ontologia_cultivos.asl#L1) · [Publicación de la estación](../src/env/devices/EstacionMeteorologica.java#L82) · [Control de riego](../src/agt/inc/control_riego.asl#L1)

La madurez avanza con estación activa y condiciones idóneas. La parcela conserva el progreso durante una pausa. El suelo empieza con un valor aleatorio entero de 35 a 85 %, pierde 0,10 puntos porcentuales/s y recibe 0,50 puntos/s con riego y 0,50 puntos por mm de lluvia. Para regar, Jason comprueba estación, cultivo, lluvia cero y cosechabilidad. Arranca por debajo del mínimo de humedad del perfil y detiene al alcanzar su máximo o al perder las condiciones de control. El horario y el caudal son parámetros del artefacto. El balance de humedad en Java emplea el aporte fijo anterior. [Suelo y crecimiento](../src/env/devices/Parcela.java#L36) · [Maduración y cosecha](../src/env/devices/Parcela.java#L193) · [Umbrales de riego](../src/agt/inc/ontologia_cultivos.asl#L78) · [Configuración del riego](../src/env/devices/SistemaRiego.java#L15)

`EstadoParcela` separa las banderas arable, cultivable, cosechable y regado de la madurez y del texto de estado. Los estados de arranque incluyen «Sin sembrar». Después se observan «En crecimiento», «Cosechable», «Cosechada» y textos de riesgo o daño. El texto se deja abierto porque las operaciones enlazadas aceptan un motivo. «Sembrando», «Recolectando» y «Esperando recursos» son estados de presentación que el monitor construye a partir de las labores y solicitudes. `ultimaCosecha` enlaza el corte de una parcela con una cosecha, su perfil y su producción. [Estado físico](../src/env/devices/Parcela.java#L259) · [Estado de presentación](../src/agt/inc/monitor_cultivos.asl#L8)

## Recursos, labores y asignación

| Tipo de maquinaria | Artefactos | Unidades por artefacto | CV | Mantenimiento km | Cobertura m²/km |
|---|---|---:|---:|---:|---:|
| Tractor | `tractor1`, `tractor2`, `tractor3` | 1 | 150 | 25 | 3 000 |
| Arado | `arado1` | 2 | 0 | 20 | 3 000 |
| Abonadora | `abonadora1` | 1 | 0 | 20 | 3 000 |
| Cosechadora | `cosechadora1` | 2 | 150 | 20 | 3 000 |
| Remolque | `remolque1` | 2 | 0 | 20 | 3 000 |
| Fumigadora | `fumigadora1` | 1 | 120 | 15 | 1 000 |
| Excavadora | `excavadora1` | 1 | 200 | 20 | 500 |

Cada material empieza con 10 unidades y `peligroso = false`. Hay un artefacto por semilla y uno para azadas. `semilla_maiz → semillaDe → maiz` distingue el stock físico del perfil biológico. `Azada` y `Herramienta` reflejan las dos clases Java que especializan `Material`. El recurso que se pide mediante `recurso(tractor,N)` es un tipo y puede satisfacerse reservando varias instancias. La adquisición física se registra con `Reserva → reservaRecurso` y su cantidad. El gestor repone 10 unidades al percibir existencias de 2 o menos. [Inventario](../agricolitas.jcm#L82) · [Disponibilidad y reposición](../src/agt/gestor_de_recursos.asl#L120) · [Azada](../src/env/material/Azada.java#L3)

| Labor | Lote por fracción de superficie | Equipos y temporización |
|---|---|---|
| Siembra | Un tractor, un arado y una unidad de la semilla elegida por cada 1 000 000 m² o fracción. Si existe una cosecha anterior, se añade una sola abonadora al total. | Equipos = mínimo de tractores y arados. Cada equipo cubre 250 m²/s. |
| Cosecha | Una cosechadora, un tractor y un remolque por cada 10 000 m² o fracción. | Equipos = mínimo de cosechadoras, tractores y remolques. Cada equipo cubre 500 m²/s. |

Por ejemplo, en 5 000 m² una primera siembra de trigo requiere un tractor, un arado y una unidad de semilla de trigo. Con un equipo corresponden **20 s de labor**. Para una cosecha de trigo en esa superficie, corresponden **10 s** y **3 000 kg** si llega a cosecharse. Son resultados de las reglas aplicadas a la configuración. El grafo no afirma que esas labores hayan ocurrido. [Recetas y duración](../src/agt/inc/ontologia_cultivos.asl#L30) · [Espera de labor](../src/agt/gestor_de_cultivos.asl#L174) · [Producción en Java](../src/env/devices/Parcela.java#L259)

La duración se redondea hacia arriba con mínimo de un segundo. En una labor completada se imputa por tipo el mayor valor entre 0,1 km y el cociente área/cobertura, repartido entre artefactos en proporción a sus unidades. Un fallo de labor libera las máquinas sin imputar ese recorrido. Una siembra fallida repone el material adquirido. Java pasa la máquina a mantenimiento al alcanzar su umbral o por avería. El gestor también aplica mantenimiento preventivo desde el 85 % cuando hay disponibilidad. La intervención restablece el contador de km. [Imputación y liberación](../src/agt/inc/kilometraje_parcela.asl#L6) · [Compensación de siembra](../src/agt/inc/siembra_participante.asl#L82) · [Mantenimiento](../src/env/maquinaria/Maquinaria.java#L53) · [Regla preventiva](../src/agt/gestor_de_recursos.asl#L133)

## Organización y agentes

| Instancia | Papel en la aplicación |
|---|---|
| `ag_cultivo` | Gestor de cultivos y postor con urgencia 20. Solicita lotes, regula el riego, puede resolver el reinicio de parcela y participa en votaciones. |
| `ag_cultivo2`, `ag_cultivo3` | Postores auxiliares con urgencias 65 y 95. Desempeñan el rol Moise `gestor_cultivos`. |
| `ag_recursos` | Gestiona maquinaria y material, confirma o rechaza reservas, subasta un tractor y resuelve incidencias de recursos. |
| `ag_ambiente` | Activa estaciones, publica clima y suelo, responde a incidencias ambientales y comunica las desencadenadas por tormenta o meteorito. |
| `ag_incidencias` | Recluta resolutores, registra el resultado del expediente y coordina las votaciones. |

En `o`, el grupo `expl1` es responsable de `op_expl1`, instancia de `operacion_explotacion`. Los otros tres esquemas especificados son `cosecha_parcela`, `gestion_incidencia` y `votacion_catastrofe`. El grafo conserva seis roles con su herencia, los enlaces de comunicación y autoridad, las misiones con sus límites de participantes, los objetivos y los operadores de sus planes. `ordenEnPlan` corresponde a los hijos de secuencias. Las diez normas vinculan rol, misión y modalidad. Por ejemplo, `n_resolver_inc` concede permiso a `resolutor_incidencias` para `m_resolver_incidencia`. El participante compromete esa misión cuando tiene el permiso y la tarea del esquema. [Configuración del grupo](../agricolitas.jcm#L99) · [Organización](../src/org/org.xml#L14) · [Compromiso Jason](../src/agt/inc/fipa_recruiting_participant.asl#L15)

## Protocolos y resultados

**Reserva de siembra y cosecha.** `ag_cultivo` envía `request` con ID, parcela, cultivo y lista de recursos. `agree` acepta tramitar. La ejecución espera además `inform reserva_*(Id,ok,L)` con el lote correlacionado. `refuse` expresa indisponibilidad, `not_understood` una petición inválida y `failure` un fallo operativo. El resultado de la labor regresa mediante `inform` o `failure`. Recursos devuelve las adquisiciones antes de confirmar el cierre. Los reenvíos conservan el identificador. Los reintentos tras espera pueden abrir otro ID. La cosecha tiene aviso explícito de devolución pendiente. [Siembra, iniciador](../src/agt/inc/siembra_iniciador.asl#L32) · [Siembra, proveedor](../src/agt/inc/siembra_participante.asl#L4) · [Cosecha, iniciador](../src/agt/inc/cosecha_iniciador.asl#L29) · [Cosecha, proveedor](../src/agt/inc/cosecha_participante.asl#L29)

**Reclutamiento de incidencias.** El iniciador envía `proxy(incidencia(Tipo),resolver(Id,Tipo,Detalles,Yo),max_agentes(1))`. El coordinador valida el formato y el ID, consulta el DF y excluye al solicitante y a sí mismo. Prueba los candidatos sucesivamente con `request`. Si uno acepta, el coordinador notifica `proxy_done`. El resolutor comunica al solicitante el resultado efectivo y, por separado, al coordinador el cierre o el fallo de ejecución. Se distinguen `no_match` (sin candidatos), `proxy_failed` (rechazos agotados) y el fallo posterior a la asignación. Dos agentes pueden anunciar `problema_riego`. [Iniciador](../src/agt/inc/fipa_recruiting_initiator.asl#L12) · [Coordinador](../src/agt/coordinador_de_incidencias.asl#L157) · [Respuestas del resolutor](../src/agt/inc/fipa_recruiting_participant.asl#L36)

**Subasta inglesa.** El gestor intenta prerreservar un tractor al cabo de 1 500 ms y consulta el servicio DF `postor_subasta`. La primera ronda anuncia 30 puntos y las sucesivas suben 15. Cada ronda termina al recibir todas las respuestas o a los 2 000 ms. Solo se admite la primera respuesta válida del postor activo. Una única puja gana. Con varias, el primer pujador de la lista queda como líder provisional y todos los pujadores pasan a la ronda siguiente. Con cero pujas se conserva el líder y el precio anteriores. Si nunca hubo líder, la subasta queda desierta con precio 0. La ausencia inicial de postores finaliza directamente sin abrir la GUI de subasta. Tras una adjudicación se simulan 10 000 ms de uso y se libera el tractor. El precio representa urgencia. [Prerreserva y liberación](../src/agt/gestor_de_recursos.asl#L71) · [Rondas y adjudicación](../src/agt/inc/subasta_inglesa_iniciador.asl#L23) · [Estrategia de puja](../src/agt/inc/subasta_inglesa_participante.asl#L11)

**Votación.** El coordinador programa el primer intento a los 10 000 ms y puede recibir una petición manual del registro. Forma el censo desde `play` en `expl1`, elimina duplicados y excluye a los postores auxiliares. Las opciones configuradas son 0, 20, 40, 60, 80 y 100. La urna exige que quien llama a `vote` figure todavía en el censo y que la opción esté permitida. Cierra al votar todos, al cumplirse 5 000 ms o mediante `close`. Redondea la media de los votos recibidos y la acota a 0–100. Sin votos devuelve 0. Los agentes observan la señal `catastrofe_ocurrida(Ronda,Tipo,Media,Objetivo)`. Los planes de cada agente eligen la opción más próxima a su puntuación de riesgo. [Censo y apertura](../src/agt/coordinador_de_incidencias.asl#L16) · [Emisión desde el esquema](../src/agt/inc/votacion_catastrofes.asl#L5) · [Cierre y media](../src/env/voting/Catastrofes.java#L106)

| Media inclusive | Clasificación | Efecto y respuesta posible |
|---:|---|---|
| 0–14 | `ninguna` | Se publica el resultado con objetivo `ninguno`. |
| 15–39 | `sequia_extrema` | Se elige parcela, se corta el riego y se reduce la humedad. Se intenta inyectar clima seco en su estación. Cultivos notifica sequía y puede ajustar el caudal a 45 L/min tras la resolución. |
| 40–54 | `plaga_gamusinos` | Se marca la parcela y se pausa el crecimiento. Cultivos solicita diagnóstico de plaga, después fumigación y, tras su resolución, recupera la parcela. |
| 55–69 | `tormenta_electrica` | Puede inyectar clima extremo y averiar una máquina. El objetivo anunciado es la máquina si se encontró, o la estación disponible. Ambiente solicita atención de avería al recibir un objetivo. |
| 70–100 | `meteorito` | Interrumpe la producción de una parcela. Ambiente contempla desescombro, reinicio y análisis de radiación. El código contiene dos planes aplicables al mismo evento. El análisis de radiación carece de proveedor registrado. |

Se han modelado por separado la categoría por umbral, el resultado de la ronda, el episodio y los efectos sobre artefactos. La elección de objetivos y las operaciones enlazadas dependen del entorno. Las relaciones de la tabla describen los caminos del código y permiten representar fallos parciales. [Selección y efectos](../src/env/voting/Catastrofes.java#L175) · [Operaciones de parcela](../src/env/devices/Parcela.java#L313) · [Respuesta de cultivos](../src/agt/gestor_de_cultivos.asl#L78) · [Planes de ambiente](../src/agt/supervisor_ambiental.asl#L145)

## Restricciones e indicadores

Los dominios distinguen el artefacto, sus lecturas, los perfiles y las interacciones. Los rangos cerrados incluyen los estados operativa/mantenimiento, encendido/apagado y abierta/cerrada con los literales del simulador. Los porcentajes de suelo y madurez y la media de la urna llevan límites inclusivos. El área de cada parcela registrada es positiva, las cantidades de adquisición son enteras positivas y los tiempos del perfil son positivos. Las mediciones climáticas admiten los extremos inyectados por catástrofe.

`Labor` tiene exactamente una parcela y un perfil. Cada voto pertenece a una ronda y a un votante. Cada respuesta de subasta pertenece a una ronda y a un postor. Un resultado de subasta admite como máximo un ganador, que puede faltar. La relación entre espacio de trabajo y artefacto, la asociación riego/parcela y la relación subasta/ronda tienen inversas. La cadena subasta → ronda → puja permite inferir las pujas recibidas. Las disjunciones incluyen maquinaria/material, siembra/cosecha y puja/retiro. La disjunción entre agente y rol permite que un mismo agente desempeñe varios cometidos. Las cardinalidades OWL se interpretan con mundo abierto. La comprobación del inventario explícito se hizo adicionalmente contra el JCM.

En **Individuals → Indicador**, cada definición señala fuente, unidad y método de obtención. Se incluyen producción y rendimiento de la última cosecha, madurez, disponibilidad de maquinaria, km desde mantenimiento, recuento y proporción de resolución de incidencias, duración programada de labor, precio final y media de votación. Para acumular producción histórica se precisarían observaciones sucesivas. El registro de cada parcela conserva la última cosecha. [Producción](../src/env/devices/Parcela.java#L259) · [Contadores](../src/env/gui/RegistroIncidencias.java#L48) · [Resultados de subasta](../src/env/gui/RegistroSubastas.java#L159)

## Consulta de ejemplo

Esta consulta SPARQL sobre cualquiera de los dos archivos devuelve los tres tractores configurados, su disponibilidad inicial y el intervalo de 25 km.

```sparql
PREFIX : <urn:agricolitas:ontologia#>
SELECT ?tractor ?disponibles ?intervaloKm WHERE {
  ?tractor a :Tractor ;
           :lecturaInicial ?lectura ;
           :kmMantenimiento ?intervaloKm .
  ?lectura :unidadesDisponibles ?disponibles .
}
ORDER BY ?tractor
```

## Diccionario de clases y propiedades

Cada fila da el dominio y, junto a cada propiedad, su rango. El signo ×1 señala una propiedad funcional (como máximo un valor). Las cardinalidades de existencia se especifican aparte en los axiomas de clase. Las subclases heredan las propiedades de sus padres.

| Dominio | Propiedades de objeto y rangos | Propiedades de datos y rangos |
|---|---|---|
| `Agente` | `enfocaAlArranque` → `Artefacto`<br>`capazDeResolver` → `TipoIncidencia`<br>`puedeAtenderConsecuenciaDe` → `TipoCatastrofe`<br>`reaccionaAnte` → `TipoCatastrofe`<br>`participaComo` → `FuncionProtocolo`<br>`desempenaRol` → `Rol` | `urgencia` → `xsd:integer` ×1<br>`entradaDirectorio` → `xsd:string` |
| `Artefacto` | `perteneceAlWorkspace` → `Workspace`<br>`lecturaInicial` → `LecturaEstado` | `nombreArtefacto` → `xsd:string` ×1 |
| `Catastrofe` | `tipoEpisodio` → `TipoCatastrofe` ×1<br>`afectaA` → `Artefacto`<br>`originaIncidencia` → `Incidencia` | — |
| `CategoriaResultado` | — | `umbralInferior` → `entero 0–100` ×1<br>`umbralSuperior` → `entero 0–100` ×1 |
| `Cosecha` | — | `produccionKg` → `xsd:decimal` ×1 |
| `DecisionSolicitud` | `respondeSolicitud` → `SolicitudRecursos` ×1<br>`comunicadaEn` → `Mensaje` ×1<br>`unidadesConfirmadas` → `Requisito` | `actoDecision` → `agree, inform, refuse, failure, not_understood` ×1<br>`motivoDecision` → `xsd:string` ×1 |
| `Efecto` | — | `empleaOperacion` → `xsd:string` ×1 |
| `Esquema` | `incluyeMision` → `Mision`<br>`objetivoRaiz` → `Objetivo` ×1 | — |
| `EstadoEstacion` | — | `estadoEstacion` → `inactiva, activa` ×1 |
| `EstadoMaquina` | — | `unidadesDisponibles` → `xsd:nonNegativeInteger` ×1<br>`kmRecorridos` → `xsd:decimal` ×1<br>`estadoMaquina` → `operativa, mantenimiento` ×1 |
| `EstadoMaterial` | — | `cantidadStock` → `xsd:nonNegativeInteger` ×1 |
| `EstadoParcela` | `cultivoActual` → `PerfilCultivo` ×1<br>`ultimaCosecha` → `Cosecha` ×1 | `arable` → `xsd:boolean` ×1<br>`cultivable` → `xsd:boolean` ×1<br>`cosechable` → `xsd:boolean` ×1<br>`regado` → `xsd:boolean` ×1<br>`madurezPct` → `entero 0–100` ×1<br>`estadoCultivo` → `xsd:string` ×1<br>`humedadParcelaPct` → `decimal 0–100` ×1 |
| `EstadoRiego` | — | `estadoRiego` → `apagado, encendido` ×1<br>`caudalLMin` → `xsd:decimal` ×1<br>`horario` → `xsd:string` ×1 |
| `EstadoUrna` | — | `estadoUrna` → `open, closed` ×1<br>`contadorRondas` → `xsd:nonNegativeInteger` ×1 |
| `Explotacion` | `workspaceAgricola` → `Workspace`<br>`organizacionAgricola` → `Organizacion` | — |
| `GestorCultivos` | `gestionaParcela` → `Parcela`<br>`gestionaRiego` → `SistemaRiego` | — |
| `GestorRecursos` | `administra` → `Recurso` | `criterioPreventivoPct` → `entero 0–100` ×1<br>`umbralReposicion` → `xsd:nonNegativeInteger` ×1<br>`unidadesReposicion` → `xsd:positiveInteger` ×1 |
| `Grupo` | `grupoDe` → `Organizacion` ×1<br>`miembro` → `Agente`<br>`responsableDe` → `InstanciaEsquema` | — |
| `Incidencia` | `notificadaPor` → `Agente` ×1<br>`coordinadaPor` → `CoordinadorIncidencias` ×1<br>`tipoIncidencia` → `TipoIncidencia` ×1<br>`objetivoIncidencia` → `Artefacto`<br>`candidato` → `Agente`<br>`asignadaA` → `Agente`<br>`resueltaPor` → `Agente`<br>`incidenciaDerivada` → `Incidencia` | `estadoIncidencia` → `buscando, esperando_respuesta, asignada, resuelta, fallida`<br>`detallesIncidencia` → `xsd:string` ×1<br>`resultadoIncidencia` → `xsd:string` ×1 |
| `Indicador` | `fuenteIndicador` → `Artefacto` | `unidadIndicador` → `xsd:string` ×1<br>`obtencion` → `xsd:string` ×1 |
| `InstanciaEsquema` | `instanciaDeEsquema` → `Esquema` ×1 | — |
| `Interaccion` | `sigueProtocolo` → `Protocolo`<br>`esquemaDeInteraccion` → `InstanciaEsquema` | `idCorrelacion` → `xsd:string` ×1 |
| `InyeccionClimatica` | — | `temperaturaInyectada` → `xsd:decimal` ×1<br>`presionInyectada` → `xsd:decimal` ×1<br>`vientoInyectado` → `xsd:decimal` ×1<br>`lluviaInyectada` → `xsd:decimal` ×1<br>`humedadInyectada` → `xsd:decimal` ×1 |
| `Labor` | `enParcela` → `Parcela` ×1<br>`paraCultivo` → `PerfilCultivo` ×1<br>`aplicaReceta` → `RecetaLabor` ×1<br>`tieneReserva` → `Reserva` | `equiposCompletos` → `xsd:positiveInteger` ×1<br>`duracionSeg` → `xsd:positiveInteger` ×1 |
| `LecturaEstado` | `lecturaDe` → `Artefacto` ×1 | `estadoDeArranque` → `xsd:boolean` ×1 |
| `Maquinaria` | — | `potenciaCV` → `xsd:decimal` ×1<br>`unidadesTotales` → `xsd:nonNegativeInteger` ×1<br>`kmMantenimiento` → `xsd:decimal` ×1 |
| `Material` | — | `peligroso` → `xsd:boolean` ×1 |
| `Medicion` | `mideParcela` → `Parcela` ×1<br>`procedeDe` → `Estacion` ×1 | `sesion` → `xsd:nonNegativeInteger` ×1<br>`numeroMuestra` → `xsd:nonNegativeInteger` ×1 |
| `MedicionClima` | — | `temperaturaC` → `xsd:decimal` ×1<br>`presionHpa` → `xsd:decimal` ×1<br>`vientoKmh` → `xsd:decimal` ×1<br>`lluviaMm` → `xsd:decimal` ×1<br>`humedadAirePct` → `xsd:decimal` ×1 |
| `MedicionSuelo` | — | `humedadSueloPct` → `decimal 0–100` ×1 |
| `Mensaje` | `emisor` → `Agente` ×1<br>`destinatario` → `Agente` ×1<br>`instanciaPatron` → `PatronMensaje` ×1<br>`enInteraccion` → `Interaccion` ×1 | — |
| `Mision` | `objetivoDeMision` → `Objetivo` | `minAgentes` → `xsd:nonNegativeInteger` ×1<br>`maxAgentes` → `xsd:nonNegativeInteger` ×1 |
| `Norma` | `regulaRol` → `Rol` ×1<br>`regulaMision` → `Mision` ×1 | `modalidad` → `obligation, permission` ×1 |
| `Objetivo` | `subobjetivo` → `Objetivo` | `operadorPlan` → `xsd:string` ×1<br>`ordenEnPlan` → `xsd:positiveInteger` ×1<br>`plazoObjetivo` → `xsd:string` ×1 |
| `Parcela` | `tieneEstacion` → `Estacion`<br>`tieneRiego` → `SistemaRiego` | `idParcela` → `xsd:string` ×1<br>`areaM2` → `decimal > 0` ×1 |
| `PatronMensaje` | `desdeFuncion` → `FuncionProtocolo` ×1<br>`haciaFuncion` → `FuncionProtocolo` ×1 | `actoComunicativo` → `xsd:string` ×1<br>`contenido` → `xsd:string` ×1<br>`tipoRepresentado` → `xsd:string` |
| `PerfilCultivo` | — | `temperaturaMinC` → `xsd:decimal` ×1<br>`temperaturaMaxC` → `xsd:decimal` ×1<br>`aireMinPct` → `decimal 0–100` ×1<br>`aireMaxPct` → `decimal 0–100` ×1<br>`sueloMinPct` → `decimal 0–100` ×1<br>`sueloMaxPct` → `decimal 0–100` ×1<br>`vientoMaxKmh` → `xsd:decimal` ×1<br>`lluviaMaxMm` → `xsd:decimal` ×1<br>`presionMinHpa` → `xsd:decimal` ×1<br>`presionMaxHpa` → `xsd:decimal` ×1<br>`rendimientoKgM2` → `xsd:decimal` ×1<br>`maduracionMs` → `xsd:positiveInteger` ×1 |
| `Protocolo` | `definePatron` → `PatronMensaje` | `precioInicial` → `xsd:integer` ×1<br>`incremento` → `xsd:integer` ×1<br>`plazoMs` → `xsd:positiveInteger` ×1<br>`opcionConfigurada` → `xsd:integer`<br>`operacionDelProtocolo` → `xsd:string`<br>`senalDelProtocolo` → `xsd:string`<br>`esperaReintentoMs` → `xsd:positiveInteger` ×1<br>`vigilanciaMs` → `xsd:positiveInteger` ×1<br>`demoraInicialMs` → `xsd:positiveInteger` ×1<br>`usoTrasSubastaMs` → `xsd:positiveInteger` ×1 |
| `Puja` | `pujaEnRonda` → `RondaSubasta` ×1 | `importe` → `xsd:integer` ×1 |
| `RecetaLabor` | `paraPerfil` → `PerfilCultivo`<br>`requiereLinea` → `Requisito` | `areaPorLoteM2` → `decimal > 0` ×1<br>`ritmoM2Seg` → `decimal > 0` ×1 |
| `Recurso` | `deTipo` → `TipoRecurso` ×1 | — |
| `Requisito` | `requiereTipo` → `TipoRecurso` ×1 | `cantidadRequerida` → `xsd:positiveInteger` ×1<br>`criterioCantidad` → `xsd:string` ×1 |
| `Reserva` | `reservaRecurso` → `Recurso` ×1<br>`asignacionDe` → `SolicitudRecursos` ×1 | `unidadesReservadas` → `xsd:positiveInteger` ×1<br>`kmImputados` → `xsd:decimal` ×1 |
| `RespuestaSubasta` | `respuestaEn` → `RondaSubasta` ×1<br>`ofertadaPor` → `Agente` ×1 | — |
| `ResultadoSubasta` | `ganador` → `Agente` ×1 | `precioFinal` → `xsd:integer` ×1<br>`estadoFinalSubasta` → `FINALIZADA, DESIERTA` ×1 |
| `ResultadoVotacion` | `clasificacion` → `CategoriaResultado` ×1<br>`objetivoAnunciado` → `Artefacto` ×1<br>`episodio` → `Catastrofe` | `mediaResultado` → `entero 0–100` ×1 |
| `Retiro` | — | `motivoRetiro` → `xsd:string` ×1 |
| `Rol` | `heredaRol` → `Rol`<br>`comunicaConRol` → `Rol`<br>`autoridadSobreRol` → `Rol` | — |
| `RondaSubasta` | `rondaDeSubasta` → `Subasta` ×1<br>`activoEnRonda` → `Agente`<br>`liderProvisional` → `Agente`<br>`respuestaDeRonda` → `RespuestaSubasta`<br>`pujaDeRonda` → `Puja` | `numeroRondaSubasta` → `xsd:positiveInteger` ×1<br>`precioRonda` → `xsd:integer` ×1<br>`motivoCierre` → `completa, timeout` ×1 |
| `Semilla` | `semillaDe` → `PerfilCultivo` ×1 | — |
| `SistemaRiego` | `riegaParcela` → `Parcela` ×1 | `tipoRiego` → `aspersion, goteo` ×1 |
| `SolicitudRecursos` | `solicitaLabor` → `Labor` ×1<br>`lineaSolicitada` → `Requisito`<br>`emisorSolicitud` → `Agente` ×1<br>`receptorSolicitud` → `Agente` ×1 | `estadoSolicitud` → `solicitada, aceptada, ejecutando, cerrando, devolviendo, esperando, bloqueada, terminada`<br>`faseProveedor` → `reservando, asignada, devolviendo, cerrada` |
| `Subasta` | `subastaRecurso` → `Maquinaria` ×1<br>`subastador` → `GestorRecursos` ×1<br>`participanteSubasta` → `Agente`<br>`tieneRonda` → `RondaSubasta`<br>`resultadoSubasta` → `ResultadoSubasta` ×1<br>`recibePuja` → `Puja` | — |
| `SupervisorAmbiental` | `supervisa` → `Estacion` | — |
| `TipoCatastrofe` | `preveEfecto` → `Efecto`<br>`puedeMotivar` → `TipoIncidencia` | — |
| `TipoMaquinaria` | — | `coberturaM2PorKm` → `decimal > 0` ×1 |
| `Votacion` | `urnaDeRonda` → `Urna` ×1<br>`tieneVotante` → `Agente`<br>`resultadoVotacion` → `ResultadoVotacion` ×1 | `numeroVotacion` → `xsd:positiveInteger` ×1<br>`opcionDeRonda` → `xsd:integer` |
| `Voto` | `votoDe` → `Agente` ×1<br>`votoEn` → `Votacion` ×1 | `valorVoto` → `xsd:integer` ×1 |
| `Workspace` | `contieneArtefacto` → `Artefacto` | — |

Las restantes clases especializan tipos del diccionario o definen conceptos sin propiedades propias declaradas.

`Abonadora` (Abonadora), `Arado` (Arado), `Azada` (Lote de azadas), `CoordinadorIncidencias` (Coordinador de incidencias), `Cosechadora` (Cosechadora), `Estacion` (Estación meteorológica), `Excavadora` (Excavadora), `Fumigadora` (Fumigadora), `FuncionProtocolo` (Función del interlocutor en un protocolo), `Herramienta` (Herramienta), `MonitorAmbiental` (Monitor ambiental por parcela), `MonitorCultivos` (Monitor de cultivos y registro de altas), `Organizacion` (Organización Moise), `Postor` (Agente con estrategia de puja), `RegistroIncidencias` (Registro de incidencias), `RegistroSubastas` (Registro de subastas e inventario), `Remolque` (Remolque), `Siembra` (Preparación y siembra), `SolicitudCosecha` (Solicitud de cosecha), `SolicitudSiembra` (Solicitud de siembra), `TipoIncidencia` (Tipo de incidencia), `TipoRecurso` (Tipo de recurso solicitado), `Tractor` (Tractor), `Urna` (Artefacto de votación de catástrofes).

## Firmas de mensajes

Las variables se han normalizado para facilitar la lectura. Cada fila es un patrón de comunicación posible, incluidos reenvíos y ramas de fallo. La votación usa las operaciones de artefacto descritas arriba.

| Protocolo | Función emisora → receptora | Performativa | Contenido |
|---|---|---|---|
| `recruiting` | solicitante inc → reclutador | `proxy` | `proxy(incidencia(Tipo),resolver(Id,Tipo,Detalles,Yo),max_agentes(1))` |
| `recruiting` | reclutador → solicitante inc | `agree` | `proxy_aceptado(Id)` |
| `recruiting` | reclutador → solicitante inc | `refuse` | `motivo(Id,Motivo)` |
| `recruiting` | reclutador → resolutor | `request` | `resolver(Id,Tipo,Detalles,Solicitante)` |
| `recruiting` | resolutor → reclutador | `agree` | `incidencia_aceptada(Id)` |
| `recruiting` | resolutor → reclutador | `refuse` | `incidencia_rechazada(Id,sin_medios)` |
| `recruiting` | reclutador → solicitante inc | `inform` | `proxy_done(Id,Reclutado)` |
| `recruiting` | reclutador → solicitante inc | `failure` | `no_match(Id,Tipo)` |
| `recruiting` | reclutador → solicitante inc | `failure` | `proxy_failed(Id,Tipo)` |
| `recruiting` | resolutor → solicitante inc | `inform` | `incidencia_resuelta(Id,Tipo,Resultado)` |
| `recruiting` | resolutor → reclutador | `inform` | `incidencia_cerrada(Id,Resultado)` |
| `recruiting` | resolutor → solicitante inc | `failure` | `incidencia_fallida(Id,Tipo,Motivo)` |
| `recruiting` | resolutor → reclutador | `failure` | `incidencia_fallida_ejecucion(Id,Motivo)` |
| `inglesa` | subastador → postor | `inform` | `inicio_subasta(Id,Recurso,PrecioInicial)` |
| `inglesa` | subastador → postor | `cfp` | `cfp_subasta(Id,Ronda,Recurso,Precio)` |
| `inglesa` | postor → subastador | `propose` | `puja(Id,Ronda,Precio)` |
| `inglesa` | postor → subastador | `refuse` | `retiro(Id,Ronda,supera_urgencia)` |
| `inglesa` | subastador → postor | `accept_proposal` | `puja_aceptada(Id,Ronda,Precio)` |
| `inglesa` | subastador → postor | `reject_proposal` | `puja_rechazada(Id,Ronda,supera_otra_puja)` |
| `inglesa` | subastador → postor | `inform` | `resultado_subasta(Id,Recurso,Ganador,PrecioFinal)` |
| `reservaSiembra` | solicitante lote → proveedor lote | `request` | `solicitud_siembra(Id,P,C,L)` |
| `reservaSiembra` | proveedor lote → solicitante lote | `agree` | `reserva_siembra(Id)` |
| `reservaSiembra` | proveedor lote → solicitante lote | `inform` | `reserva_siembra(Id,ok,L)` |
| `reservaSiembra` | proveedor lote → solicitante lote | `refuse` | `reserva_siembra(Id,Motivo)` |
| `reservaSiembra` | proveedor lote → solicitante lote | `failure` | `reserva_siembra(Id,fallo_reserva(Motivo))` |
| `reservaSiembra` | proveedor lote → solicitante lote | `not_understood` | `reserva_siembra(IdOMsg,Motivo)` |
| `reservaSiembra` | proveedor lote → solicitante lote | `inform` | `espera_siembra(Id,5000)` |
| `reservaSiembra` | solicitante lote → proveedor lote | `inform` | `resultado_siembra(Id,sembrada)` |
| `reservaSiembra` | solicitante lote → proveedor lote | `failure` | `resultado_siembra(Id,Motivo)` |
| `reservaSiembra` | proveedor lote → solicitante lote | `inform` | `cierre_siembra(Id,Estado)` |
| `reservaCosecha` | solicitante lote → proveedor lote | `request` | `solicitud_cosecha(Id,P,C,L)` |
| `reservaCosecha` | proveedor lote → solicitante lote | `agree` | `reserva_cosecha(Id)` |
| `reservaCosecha` | proveedor lote → solicitante lote | `inform` | `reserva_cosecha(Id,ok,L)` |
| `reservaCosecha` | proveedor lote → solicitante lote | `refuse` | `reserva_cosecha(Id,Motivo)` |
| `reservaCosecha` | proveedor lote → solicitante lote | `failure` | `reserva_cosecha(Id,fallo_reserva(Motivo))` |
| `reservaCosecha` | proveedor lote → solicitante lote | `not_understood` | `reserva_cosecha(IdOMsg,Motivo)` |
| `reservaCosecha` | proveedor lote → solicitante lote | `inform` | `espera_cosecha(Id,5000)` |
| `reservaCosecha` | solicitante lote → proveedor lote | `inform` | `resultado_cosecha(Id,cosechada)` |
| `reservaCosecha` | solicitante lote → proveedor lote | `failure` | `resultado_cosecha(Id,Motivo)` |
| `reservaCosecha` | proveedor lote → solicitante lote | `inform` | `cierre_cosecha(Id,Estado)` |
| `reservaCosecha` | proveedor lote → solicitante lote | `inform` | `devolucion_cosecha(Id)` |
| `meteorologia` | suscriptor → proveedor clima | `subscribe` | `meteorologia` |
| `meteorologia` | proveedor clima → suscriptor | `inform` | `estado_meteorologia(Id,E,S)` |
| `meteorologia` | proveedor clima → suscriptor | `inform` | `medicion_meteorologica(Id,E,N,T,P,V,L,H)` |
| `meteorologia` | proveedor clima → suscriptor | `inform` | `cambio_suelo(Id,E,N)` |
| `meteorologia` | suscriptor → proveedor clima | `request` | `consultar_suelo(Id,E,Q)` |
| `meteorologia` | proveedor clima → suscriptor | `inform` | `respuesta_suelo(Id,E,Q,N,H)` |
| `meteorologia` | proveedor clima → suscriptor | `inform` | `sin_suelo(Id,E,Q)` |
