# AGENTS.md — Guía de Contexto y Convenciones de Desarrollo en JaCaMo

Este documento define las directrices técnicas, arquitectura, sintaxis y **convenciones obligatorias de la asignatura** para desarrollar Sistemas Multi-Agente (MAS) con **JaCaMo 1.3.x** (**Ja**son + **CA**rtAgO + **MO**ISE).

> **Instrucción para asistentes/agentes de IA:** Al generar o modificar código para el proyecto final, cíñete estrictamente a las convenciones, versiones, plantillas y patrones documentados en este archivo (basados en el temario y el proyecto de referencia de la asignatura). **No** introduzcas librerías externas innecesarias, **no** uses configuraciones obsoletas de Jason standalone (`.mas2j` con `c4jason.CartagoEnvironment`) ni acciones obsoletas de J-MOISE+ (`jmoise.*`, `OrgManager`).

---

## 1. Enlaces de Documentación Oficial

* **Jason — Standard Internal Actions (stdlib):** https://jason-lang.github.io/api/jason/stdlib/package-summary.html
* **Jason — Standard Arithmetic & Utility Functions:** https://jason-lang.github.io/api/jason/functions/package-summary.html
* **CArtAgO (Entorno y Artefactos):** https://github.com/CArtAgO-lang/cartago
* **MOISE (Organización y ORA4MAS):** https://github.com/moise-lang/moise/tree/main

---

## 2. Arquitectura General (MAOP) y Estructura del Proyecto

El proyecto sigue el metamodelo de JaCaMo (**Multi-Agent Oriented Programming**) con separación estricta de responsabilidades:

1. **Agentes (Jason / AgentSpeak — `src/agt/`):** Comportamiento autónomo y cognitivo (arquitectura BDI).
2. **Entorno (CArtAgO — `src/env/`):** Comportamiento no autónomo, recursos compartidos, coordinación indirecta, GUIs e I/O mediante Artefactos agrupados en Workspaces.
3. **Organización (MOISE / ORA4MAS — `src/org/`):** Estructura social (grupos, roles, enlaces), funcionamiento colectivo (esquemas, objetivos, misiones) y regulación normativa (obligaciones, permisos).
4. **Despliegue (`<proyecto>.jcm`):** Define el estado inicial del MAS (agentes, workspaces, artefactos, focos, creencias/objetivos iniciales y entidad organizacional).

> **Regla de diseño:** Si una funcionalidad es un recurso compartido, reloj/temporizador, buffer, máquina de estados pasiva, GUI o pasarela I/O, impleméntala como un **Artefacto CArtAgO**, no como un agente.

### 2.1. Estructura de Carpetas Estándar

```text
.
├── build.gradle                  # JaCaMo 1.3.1 + ShadowJar + tarea testJaCaMo
├── settings.gradle               # foojay-resolver-convention 0.8.0
├── <proyecto>.jcm                # Archivo principal de despliegue del MAS
├── logging.properties            # Configuración de logs
├── src/
│   ├── agt/                      # Agentes Jason (*.asl)
│   │   └── inc/                  # Planes comunes reutilizables (*.asl)
│   ├── env/                      # Artefactos CArtAgO organizados por paquetes (*.java)
│   │   ├── devices/              # Ej.: dispositivos simulados y paneles Swing
│   │   ├── gui/                  # Ej.: consolas e interfaces gráficas
│   │   └── <dominio>/            # Paquetes específicos del dominio del proyecto
│   ├── org/                      # Especificaciones organizacionales MOISE (*.xml)
│   ├── int/                      # (Opcional) Acciones internas Java personalizadas
│   ├── java/                     # (Opcional) Clases Java auxiliares
│   ├── resources/                # (Opcional) Recursos estáticos
│   └── test/
│       ├── tests.jcm             # Lanzador de tests unitarios JaCaMo
│       └── agt/                  # Agentes de test (test-*.asl)
```

### 2.2. Comandos de Compilación, Ejecución y Tests (Gradle)

* **Ejecutar el MAS (tarea por defecto):** `./gradlew run` (o `gradlew.bat run` en Windows). Lanza `jacamo.infra.JaCaMoLauncher` con el `.jcm` principal.
* **Ejecutar tests unitarios de JaCaMo:** `./gradlew test` o `./gradlew testJaCaMo`.
* **Resolver dependencias del `.jcm`:** `./gradlew buildJCMDeps` (genera `.jcm-deps.gradle`).
* **Empaquetar JAR ejecutable:** `./gradlew shadowJar` $\rightarrow$ genera `build/libs/jacamo-<nombre>-<version>-all.jar`.
* **Limpiar compilados y logs:** `./gradlew clean`.

---

## 3. Archivo de Despliegue (`.jcm`) — Convenciones

El archivo `.jcm` en la raíz del proyecto define el estado inicial del MAS:

```jcm
mas mi_proyecto {
    agent agente1: mi_agente.asl {
        focus: vm::w.votingmachine     // Focus con namespace (recomendado)
        focus: w.hvac                  // Focus en namespace por defecto
        beliefs: preference(20), options([21,23,27])
        // goals: objetivo_inicial(Param)
    }

    workspace w {
        artifact hvac: devices.HVAC(30)
        artifact votingmachine: voting.VotingMachine()
        artifact consola: gui.GUIConsole("Consola de depuración")
    }

    organisation o: org.xml {
        group r1 : room {
            players: agente1 assistant, rc controller
            responsible-for: temp_r1
        }
        scheme temp_r1: decide_temp
    }
}
```

* **Namespaces en `focus:`:** Usar siempre el patrón `focus: <ns>::<workspace>.<artefacto>` (ej. `vm::w.votingmachine`, `c::w.c1`, `gui::consola`) cuando varios artefactos puedan compartir nombres de operaciones o propiedades, o para mantener trazabilidad clara en el código `.asl`.

---

## 4. Dimensión Agente — Jason (AgentSpeak, `.asl`)

### 4.1. Estructura e Includes Obligatorios

Mantener siempre este orden en los archivos `.asl`:
1. `/* Initial beliefs and rules */` (creencias en minúscula acabadas en `.` y reglas Prolog `:-`).
2. `/* Initial goals */` (ej. `!start.`).
3. `/* Plans */` (`@etiqueta evento : contexto <- cuerpo.`).
4. **Includes estándar al final del archivo:**

```asl
{ include("$jacamo/templates/common-cartago.asl") }
{ include("$jacamo/templates/common-moise.asl") }

// Incluir para que el agente cumpla automáticamente obligaciones organizacionales:
{ include("$moise/asl/org-obedient.asl") }
```

### 4.2. Sintaxis, Operadores y Acceso con Namespaces

* **Creencias y reglas:** Literales en minúscula (`temperature(20).`). Negación fuerte `~p` vs. negación por fallo `not p`. Reglas tipo Prolog:
  ```asl
  my_vote([H|_], P, H) :- H >= P.
  my_vote([_|T], P, V) :- my_vote(T, P, V).
  my_vote([H], _, H).
  ```
* **Objetivos:** `!g` (sub-objetivo en la misma intención), `!!g` (nueva intención concurrente; usar en bucles continuos), `?b(X)` (consulta / test goal).
* **Eventos:** `+b`, `-b`, `+!g`, `-!g` (planes de contingencia/fallo), `+?g`, `-?g`, `^!g[state(S)]`.
* **Operadores de contexto:** `&`, `|`, `not`, `=`, `==`, `\==`, `<`, `<=`, `>`, `>=`, `+`, `-`, `*`, `/`, `div`, `mod`, `**`.
* **Operadores de cuerpo:** `+b` (añadir), `-b` (eliminar), `-+b` (actualizar), `!g1 |&| !g2` (AND concurrente), `!g1 ||| !g2` (OR concurrente).
* **Anotaciones de plan:** `@nombre[atomic]` (evita intercalado de otras intenciones), `[breakpoint]`, `[all_unifs]`.
* **Uso de Namespaces de artefactos:**
  * Consultar propiedad observable: `?vm::options(Options)`, `?vm::result(R)`, `?c::count(C)`.
  * Invocar operación: `vm::vote(Papeleta)`, `vm::close`, `c::inc`, `c::inc_get(3, Cont)`, `gui::printMsg("Texto")`.
  * Reaccionar a señal o propiedad: `+c::tick <- ...` o `+!plan : vm::status("closed") <- ...`.

### 4.3. Comunicación entre Agentes (KQML)

Mediante `.send(Receptor, Performativa, Contenido [, Respuesta, Timeout])` y `.broadcast(Performativa, Contenido)`:

* `tell` / `untell`: Añade o elimina creencia en el receptor con `[source(Emisor)]`.
* `achieve` / `unachieve`: Añade o elimina objetivo `!g[source(Emisor)]`.
* `askOne` / `askAll`:
  * **Asíncrono (3 args):** `.send(rc, askOne, preference(P))` $\rightarrow$ el receptor responde con un `tell` que dispara `+preference(P)`.
  * **Síncrono (4 o 5 args):** `.send(rc, askOne, happy(X), A)` o `.send(rc, askAll, happy(X), L)` $\rightarrow$ suspende la intención hasta recibir respuesta (o `timeout` si se especifica 5.º parámetro en ms).
* `tellHow` / `untellHow` / `askHow`: Intercambio de planes en tiempo de ejecución (ej. `.send(rc, tellHow, "@pSaludar +!saludar(X) <- .print(\"Hola \", X).")` o `.send(rc, askHow, "+?preference(X)")`).
* `signal`: Envía un evento efímero al receptor sin guardarlo en su base de creencias.
* **Performativas KQML no nativas (ej. `inform`):** Gestionarlas explícitamente en el receptor con `+!kqml_received`:
  ```asl
  // Emisor
  .send(Agent, inform, llueve(true));

  // Receptor
  +!kqml_received(Agent, inform, Content, _MsgId)
      <- +Content;
         .print("Llegó: ", Content).
  ```

### 4.4. Páginas Amarillas — Directory Facilitator (DF)

Convención usada en la asignatura para registro y descubrimiento dinámico de servicios entre agentes:

* **Registrar un servicio:** `.df_register("nombre_servicio")`.
* **Suscribirse a un servicio:** `.df_subscribe("nombre_servicio")`. Al registrarse un proveedor, Jason añade automáticamente la creencia `+provider(Agente, Servicio)`:
  ```asl
  +provider(Agente, Servicio) : Servicio == "dictionary(es-ES)"
      <- .send(Agente, askAll, term("queliceros", Y)).
  ```
* **Buscar proveedores activos:** `.df_search("nombre_servicio", ListaAgentes)`.

### 4.5. Acciones Internas Estándar Más Usadas

* **Identidad y control:** `.my_name(N)`, `.all_names(L)`, `.print(...)`, `.date(Y,M,D)`, `.time(H,M,S,Ms)`, `.wait(ms | "+ev" [, timeout])`, `.at("now +3 s", "+!g")`, `.fail`, `.stopMAS`.
* **BDI:** `.desire(G)`, `.intend(G)`, `.drop_desire(G)`, `.drop_intention(G)`, `.drop_all_intentions`, `.succeed_goal(G)`, `.fail_goal(G)`, `.suspend(G)`, `.resume(G)`.
* **Creencias:** `.abolish(b(_))`, `.count(b(_), N)`, `.findall(Term, Query, List)`.
* **Listas y cadenas:** `.concat(...)`, `.length(L, N)`, `.member(X, L)`, `.nth(Idx, L, X)`, `.delete(Elem, L, L2)`, `.max(L, X)`, `.min(L, X)`, `.sort(L, Sorted)`, `.substring(Sub, Str, Pos)`.
* **Ciclo de vida y planes:** `.add_plan(P)`, `.remove_plan(Label)`, `.relevant_plans(Trig, L)`, `.create_agent(Name, Source)`, `.kill_agent(Name)`.

---

## 5. Dimensión Entorno — CArtAgO (Artefactos en Java, `src/env/`)

### 5.1. Plantilla y Primitivas de Artefactos

* Toda plantilla extiende `cartago.Artifact` (o `cartago.tools.GUIArtifact` si se usa el wrapper de Swing de CArtAgO).
* **Constructor:** `void init(...)` (los argumentos coinciden con los pasados en `.jcm` o `makeArtifact`).
* **Operaciones (`@OPERATION`):** Métodos `void`, atómicos y transaccionales (exclusión mutua garantizada; rollback del estado observable si falla).
* **Propiedades observables:** `defineObsProperty("nombre", val...)`, `getObsProperty("nombre").updateValue(val)`, `removeObsPropertyByTemplate(...)`. Al hacer `focus`, pasan a ser creencias del agente.
* **Señales:** `signal("nombre", args...)` o `signal(AgentId, "nombre", args...)`. Generan eventos efímeros (`+nombre`) sin persistir como creencias.
* **Identificar al agente invocador:** `this.getOpUserName()` o `getCurrentOpAgentId().getAgentName()`.
* **Parámetros de salida (Feedback):**
  ```java
  @OPERATION
  void inc_get(int inc, OpFeedbackParam<Integer> newValueArg) {
      ObsProperty prop = getObsProperty("count");
      int newValue = prop.intValue() + inc;
      prop.updateValue(newValue);
      newValueArg.set(newValue);
  }
  ```
* **Gestión de fallos:** `failed("mensaje")` o `failed("mensaje", "functor_razon", arg1, ...)` $\rightarrow$ capturable en Jason en `-!plan[error_msg(Msg), env_failure_reason(functor_razon(Arg1, ...))]`.
* **Operaciones internas y temporizadas:** `@INTERNAL_OPERATION` invocada con `execInternalOp("op", args...)` junto con `await_time(ms)`, `await("guarda", args...)` o `await(IBlockingCmd)`.
* **Guardas:** `@OPERATION(guard="cond")` + `@GUARD boolean cond(...)` (misma firma de parámetros).

### 5.2. Interacción Swing / Hilos Externos con Artefactos

Cuando una ventana Swing (`JFrame`) interactúa con un artefacto desde el *Event Dispatch Thread* (EDT):
* **Desde el artefacto hacia la GUI:** envolver las actualizaciones de componentes Swing en `SwingUtilities.invokeLater(() -> { ... });`.
* **Desde la GUI hacia el artefacto (sesión externa):** envolver la modificación de propiedades observables en `beginExtSession()` y `endExtSession()`:
  ```java
  artifact.beginExtSession();
  artifact.notifyNewTemperature(value);
  artifact.endExtSession();
  ```

### 5.3. Conversión de Datos Jason $\leftrightarrow$ CArtAgO

* Listas de Jason llegan a `@OPERATION` como `Object[]`. *(Precaución: Jason mapea números pequeños al tipo mínimo en Java, por ejemplo `Byte`; usar `((Number) o).intValue()` en lugar de asumir `Integer` directamente).*
* Para exponer una lista Java como propiedad observable que Jason interprete como lista (`ListTerm`), usar `jason.asSyntax.ASSyntax`:
  ```java
  ListTerm list = ASSyntax.createList();
  for (Object o : options) {
      list.add(ASSyntax.parseTerm(o.toString()));
  }
  defineObsProperty("options", list);
  ```
* Objetos Java locales (POJOs no compartidos) se manipulan en Jason con `cartago.new_obj(...)` y `cartago.invoke_obj(...)`.

### 5.4. Enlace entre Artefactos (Linkability)

1. En el artefacto destino: anotar métodos con `@LINK`.
2. En el artefacto origen: declarar puerto con `@ARTIFACT_INFO(outports = { @OUTPORT(name = "puerto") })` (o `definePort("puerto")` en `init()`) e invocar con `execLinkedOp("puerto", "nombreOp", args...)`.
3. Enlazar desde un agente con `linkArtifacts(OriginId, "puerto", TargetId)`.

---

## 6. Dimensión Organización — MOISE y ORA4MAS (`src/org/`)

### 6.1. Especificación Organizacional (`org.xml`, `os-version="0.8"`)

> **Restricción crítica:** Todos los `id` de roles, grupos, esquemas, objetivos y misiones en el XML **DEBEN empezar en minúscula** (en AgentSpeak, las mayúsculas son variables).

1. **Structural Specification (`<structural-specification>`):**
   * `<role-definitions>`: Jerarquía con `<extends role="..."/>` (raíz implícita `soc`).
   * `<group-specification id="...">`: Define `<roles>` (`min`/`max`), `<subgroups>`, `<links>` y `<formation-constraints>`.
   * **Enlaces (`<link>`):** Tipos `authority`, `communication`, `acquaintance`; `scope="intra-group|inter-group"`, `extends-subgroups="true|false"`, `bi-dir="true|false"`.
     * Para comunicar roles de **dos grupos distintos**, debe existir un **supergrupo** que los contenga y defina un enlace `inter-group` con `extends-subgroups="true"`.
     * `authority` implica `communication`; `communication` implica `acquaintance`. (El cumplimiento estricto de `authority` no está garantizado en la implementación actual).
   * **Compatibilidad de roles:** Por defecto los roles de un grupo son **incompatibles**. Para permitir que un agente adopte dos roles a la vez, añadir `<compatibility from="r1" to="r2" bi-dir="true"/>` en `<formation-constraints>`.
2. **Functional Specification (`<functional-specification>`):**
   * `<scheme id="...">`: Árbol de objetivos (`<goal id="..." ds="..." ttf="..." min="..."/>`) con `<plan operator="sequence|parallel|choice">`.
   * `<mission id="..." min="..." max="...">`: Agrupa objetivos asignables.
3. **Normative Specification (`<normative-specification>`):**
   * `<norm id="..." type="obligation|permission" role="..." mission="..."/>`.

### 6.2. Interacción Agente–Organización en JaCaMo (ORA4MAS)

* **Planes de objetivos organizacionales:** Con `org-obedient.asl` incluido, los objetivos habilitados de misiones obligatorias disparan automáticamente el plan correspondiente y notifican su cumplimiento al finalizar:
  ```asl
  +!census[scheme(temp_r1), source(self)]
      <- .findall(A, play(A, assistant, _), Censo);
         +censo_actual(Censo).
  ```
* **Compromiso con misiones de permiso (`type="permission"`):** `org-obedient.asl` compromete automáticamente las *obligaciones*, pero **no los permisos**. Para aceptar un permiso, añadir un plan reactivo:
  ```asl
  +permission(Ag, Norm, committed(Ag, Mission, Scheme), Deadline)[artifact_id(ArtId), workspace(_, W)]
      : .my_name(Ag)
      <- commitMission(Mission)[artifact_name(Scheme), wid(W)].
  ```
* **Instanciación dinámica de esquemas:**
  ```asl
  createScheme(schCafe, hacer_cafe, SchId);   // nombre en minúscula
  addScheme(schCafe);                         // añadir [artifact_id(GrArtId)] si hay varios grupos
  ```
* **Unirse/salir dinámicamente de grupos y misiones:**
  ```asl
  // Unirse
  ?group(r2, iot, GrArtId);
  focus(GrArtId);
  adoptRole(assistant)[artifact_id(GrArtId)];

  // Salir (SIEMPRE abandonar la misión antes que el rol)
  ?scheme(psch1, _, SchemeId);
  leaveMission(mInitPublish)[artifact_id(SchemeId)];
  leaveRole(assistant)[artifact_id(GrArtId)].
  ```
* **Creencias y acciones organizacionales clave:**
  * Creencias: `play(A, R, G)`, `commitment(A, M, S)`, `formationStatus(ok|nok)`, `goalState(S, G, LC, LA, State)`, `goalArgument(S, G, Arg, Val)`, `obligation(...)`, `permission(...)`.
  * Acciones: `createGroup`, `createScheme`, `adoptRole`, `leaveRole`, `addScheme`, `removeScheme`, `commitMission`, `leaveMission`, `goalAchieved`, `resetGoal`, `setArgumentValue`.

---

## 7. Tests Unitarios en JaCaMo (`src/test/`)

Los tests de agentes siguen la convención de `src/test/tests.jcm`:

```jcm
mas unit_tests {
    agent test_manager {
        goals:   create_tester_agents("./src/test/agt", ".*.asl")
        beliefs: shutdown_delay(600)
    }
    asl-path: "." "src/agt" "src/agt/inc" "src/test/agt" "src/test/inc"
              "$jacamo/test/jacamo/inc" "$jason/test/jason/inc"
}
```

Cada archivo `src/test/agt/test-<agente>.asl` incluye al agente bajo prueba y la librería `tester_agent.asl`, anotando los planes de prueba con `@[test]`:

```asl
{ include("sample_agent.asl") }
{ include("tester_agent.asl") }

@[test]
+!test_start
    <- !start;
       !assert_true( started(_,_,_,_,_,_) ).
```

---

## 8. Lista de Verificación (Errores Comunes a Evitar)

1. **Mayúsculas en identificadores:** Nunca empezar en mayúscula `id` de MOISE (`org.xml`), nombres de esquemas (`createScheme(schCafe, ...)`), ni átomos/creencias en Jason.
2. **Olvidar `focus` o el namespace:** Si un artefacto se enfoca con `vm::w.votingmachine` en el `.jcm`, acceder siempre con `vm::...` en el `.asl`. Sin `focus`, el agente puede ejecutar operaciones pero **no percibe** propiedades observables ni señales.
3. **Permisos vs. Obligaciones en MOISE:** Recordar que `org-obedient.asl` solo compromete automáticamente misiones con `type="obligation"`; las de `type="permission"` requieren un plan explícito `+permission(...) <- commitMission(...)`.
4. **Orden de salida en MOISE:** Ejecutar siempre `leaveMission(...)` antes de `leaveRole(...)`, y vaciar grupos/esquemas antes de eliminarlos.
5. **Desambiguación de artefactos:** Al trabajar con múltiples grupos, esquemas o artefactos con operaciones homónimas, usar namespaces (`ns::op`) o anotaciones `[artifact_id(Id)]` / `[artifact_name(Name)]` / `[wid(W)]`.
6. **Hilos Swing en CArtAgO:** Usar siempre `beginExtSession()` / `endExtSession()` al modificar propiedades observables desde listeners de Swing, y `SwingUtilities.invokeLater(...)` al actualizar la interfaz desde operaciones del artefacto.
7. **Tipos numéricos en listas Jason $\rightarrow$ Java:** Evitar casts rígidos como `(Integer) o` sobre elementos de `Object[]` recibidos desde Jason; usar `((Number) o).intValue()` o `o.toString()`.
8. **Señales vs. Propiedades Observables:** Usar `signal` solo para eventos efímeros; si el valor debe consultarse después en el contexto de un plan, usar `defineObsProperty`.

---


## 9. Plan de actuación para completar la cosecha

Plan aprobado por el usuario, implementado y verificado.

### Problema y objetivo

Al llegar una parcela al 100 %, el contexto del plan exige `requisitos_cosecha`, que todavía carece de definición. Se debe completar el recorrido desde la detección de madurez hasta la reserva, recolección y devolución de maquinaria. La incidencia fallida `inc_3` registra su resultado y permite continuar al gestor.

### 1. Definir los requisitos por superficie en la ontología

Se propone el siguiente dimensionamiento como regla de simulación para maíz, trigo y cebada. La unidad de superficie será el m² y las cantidades de maquinaria serán enteras.

| Recurso | Superficie cubierta por unidad | Cantidad para 5000 m² |
|---|---|---|
| Cosechadora | 10 000 m² | 1 |
| Tractor | 10 000 m² | 1 |
| Remolque | 10 000 m² | 1 |

Por cada 10 000 m² o fracción se reservará una unidad de cada recurso. El tractor arrastra el remolque de la simulación. Estos valores son una propuesta de capacidad por operación, elegida para el proyecto, y requieren revisión del usuario.

En `src/agt/inc/ontologia_cultivos.asl` se añadirán los hechos base `requisitos_cosecha(Cultivo, ListaBase)` para los tres cultivos y una regla `lote_cosecha(Cultivo, Area, ListaEscalada)`.

El número de lotes será `ceil(Area / 10000)`. Se calculará con `0 - math.floor(0 - Area / 10000)`, siguiendo el patrón existente de siembra. Se reutilizará `escalar_siembra` si mantiene exactamente el comportamiento requerido. Se validarán superficie numérica positiva, cultivo conocido y cantidades dentro del rango entero admitido.

Ejemplos de aceptación de la regla.

- 1, 5000 y 10 000 m² requieren una cosechadora, un tractor y un remolque.
- 10 001 y 20 000 m² requieren dos unidades de cada recurso.
- Superficie cero, negativa, no numérica o que exceda las cantidades admitidas debe fallar explícitamente.

### 2. Integrar los requisitos en la solicitud del gestor de cultivos

En `src/agt/inc/cosecha_iniciador.asl`, el evento `+Parcela::cosechable(true)` comprobará cultivo, superficie y ausencia de otra cosecha activa para esa parcela. `!solicitar_cosecha(Id, Parcela)` conservará su firma actual para los llamadores existentes.

Dentro de ese objetivo se consultará `Parcela::area(Area)` y se resolverá `lote_cosecha(Cultivo, Area, Requisitos)`. La lista calculada se guardará por identificador y se enviará íntegra mediante el mensaje existente.

```asl
.send(ag_recursos, request, solicitud_cosecha(Id, Parcela, Cultivo, Requisitos)).
```

La firma de `solicitar_cosecha` es un objetivo local. `solicitud_cosecha` es el contenido enviado a Recursos. Ambos usarán el mismo lote calculado desde la ontología.

Se conservarán los requisitos y el cultivo esperado durante toda la operación. Una confirmación habilitará la recolección únicamente cuando coincidan identificador y lista completa con una petición aceptada. Las confirmaciones duplicadas o tardías se atenderán según el estado guardado.

Al inicializar la supervisión se revisarán también las parcelas que ya sean cosechables. Si faltan requisitos o datos, se registrará el motivo con parcela y cultivo para evitar otra detención silenciosa.

### 3. Incorporar la cosechadora al despliegue

En `agricolitas.jcm` se añadirá un artefacto `cosechadora1` de clase `maquinaria.Cosechadora` y el foco `cosechadora::w.cosechadora1` de `ag_recursos`. El namespace coincidirá con `recurso(cosechadora, N)`.

Se propone un inventario inicial de dos cosechadoras, coherente con los dos tractores y dos remolques existentes. Se usarán como valores de simulación 150 CV y 3000 km entre mantenimientos.

Se comprobará la conversión del tercer argumento del método `Cosechadora.init`, actualmente de tipo `float`, desde el literal numérico del `.jcm`. Si la conversión falla, se seguirá el patrón de `Tractor.init`, recibiendo `double` y convirtiendo a `float` al llamar a `iniciar`.

### 4. Validar y reservar el lote en Recursos

En `src/agt/inc/cosecha_participante.asl`, Recursos contrastará parcela, superficie, cultivo y lista con `lote_cosecha` usando su propia ontología. Comprobará que la parcela sigue cosechable y conserva el cultivo solicitado.

La reserva tendrá estados explícitos por identificador, reutilizando el patrón de siembra. Cada adquisición confirmada se anotará como `unidades_reservadas(Id, Tipo, Cantidad)`. La adquisición del lote se protegerá frente a otras solicitudes procesadas por el mismo gestor.

Si falla una adquisición intermedia, se devolverán las unidades ya adquiridas antes de confirmar el fallo. Las peticiones repetidas con el mismo identificador y contenido recuperarán el estado existente. La reutilización de un identificador con datos distintos se rechazará.

Una petición duplicada durante la reserva recibirá `agree`. Tras la asignación se reenviarán `agree` e `inform` con la lista completa, para recuperar una aceptación perdida.

### 5. Cerrar la operación y devolver siempre la maquinaria

Tras ejecutar `Parcela::cosechar(CultivoEsperado)`, Cultivos enviará `inform` con `resultado_cosecha(Id, cosechada)`. Si la operación falla, enviará `failure` con `resultado_cosecha(Id, Motivo)`.

Recursos admitirá el resultado únicamente para una reserva asignada al solicitante. Pasará a estado de devolución y liberará cada unidad anotada, tanto al completar la cosecha como al fallar la parcela. El registro de cada recurso se eliminará después de confirmar su devolución.

Al completar todas las devoluciones, Recursos guardará el cierre y enviará `inform` con `cierre_cosecha(Id, Estado)`. Un resultado repetido recuperará ese cierre. Una devolución fallida conservará los registros pendientes y se reintentará, siguiendo el patrón de `devolver_siembra`.

Cultivos mantendrá la cosecha activa hasta recibir el cierre. Los reenvíos recuperarán la reserva o su cierre con el mismo identificador y contenido. Una confirmación repetida después de ejecutar la cosecha reenviará su resultado guardado. Se evitará repetir `Parcela::cosechar`.

Si los recursos están temporalmente ocupados, la parcela permanecerá lista y se programará un nuevo intento tras cinco segundos. Una petición rechazada quedará terminada y el nuevo intento usará otro identificador. Los errores de datos se registrarán con su causa.

La siembra posterior de esa parcela esperará la confirmación de cierre para que la maquinaria de cosecha vuelva a estar disponible. Se añadirá una comprobación de cosecha activa en el iniciador de siembra y se reevaluará la siembra al recibir `cierre_cosecha`.

### 6. Registrar el recorrido completo

En `src/agt/inc/monitor_cultivos.asl` y los registros de agentes se mostrarán identificador, parcela, cultivo, superficie y cantidades durante solicitud, aceptación, reserva, resultado y cierre. El monitor indicará también espera por recursos y devolución pendiente cuando corresponda.

La prueba debe permitir seguir `cosechable(true)`, `solicitud_cosecha`, `agree`, `inform`, recolección, devolución y `cierre_cosecha` para una misma operación.

### 7. Verificación antes de dar el trabajo por completado

- Ejecutar `./gradlew test` y pruebas de la regla en los límites de superficie indicados.
- Ejecutar una cosecha completa de cada cultivo con los agentes reales. Confirmar que los mensajes solicitan exactamente el lote de la ontología.
- Repetir el caso con `inc_3` fallida y comprobar que la solicitud y el cierre se producen igualmente.
- Ejecutar al menos tres ciclos seguidos en la misma parcela y verificar que cosechadoras, tractores y remolques recuperan su disponibilidad inicial después de cada cierre, descontando otras reservas activas.
- Probar recursos insuficientes, maquinaria en mantenimiento y fallo de reserva intermedia. Verificar compensación y reintento sin pérdida de unidades.
- Probar fallo al cosechar, fallo temporal al devolver y mensajes duplicados, retrasados o perdidos. Verificar una sola recolección y devolución por reserva.
- Probar solicitudes simultáneas y listas incompletas o alteradas. Comprobar exclusión por parcela y validación de cantidades.
- Verificar que la reserva de siembra de la siguiente plantación comienza después del cierre de cosecha.
- Guardar evidencias de los mensajes y disponibilidades observados mediante el flujo real del protocolo.

### Archivos previstos y comentarios

La implementación afectará a la ontología, los iniciadores y participantes de cosecha, el iniciador de siembra, el monitor y el despliegue. La clase `Cosechadora` se ajustará si lo exige la conversión de parámetros. Se reutilizarán las operaciones existentes de maquinaria.

Se comentarán los cambios de comportamiento. Los cambios en lógica de Cultivos o Recursos, incluidos sus módulos compartidos, llevarán un comentario explicativo y `Hecho por Chema`. Se informará por el chat de cualquier cambio en Supervisor ambiental, Gestor de cultivos o Coordinador de incidencias.


### Resultado de la implementación y evidencias

Se definieron los lotes de cosecha, el inventario de dos cosechadoras, los mensajes correlacionados de reserva y cierre y los reintentos. El iniciador de siembra espera el cierre de cosecha. El monitor registra explícitamente la solicitud antes de que puedan llegar respuestas, coordinando ese registro con la creación del esquema organizativo.

El parámetro de mantenimiento de `Cosechadora.init` recibe ahora `double` y se convierte al tipo empleado internamente, tras reproducir el fallo de creación del artefacto con un literal decimal del despliegue.

Las pruebas de integración utilizaron el protocolo de los agentes para solicitar recursos, cosechar y confirmar las devoluciones. Se completó una cosecha por cultivo con las duraciones originales y tres ciclos consecutivos por cultivo con maduración acelerada en una parcela temporal de prueba. En cada ciclo se comprobó la lista de recursos y que la devolución y el cierre precedieran a la siguiente solicitud de siembra. Las simulaciones conservaron la incidencia fallida `inc_3`.

Las pruebas controladas verificaron los límites de superficie, los rechazos por mantenimiento y falta de unidades, las listas alteradas, peticiones simultáneas, identificadores reutilizados, mensajes duplicados, compensación de reservas parciales y recuperación de una devolución fallida. Se comprobó que la disponibilidad de los tres recursos volviera a dos unidades en el escenario de prueba sin otras reservas.

Otra simulación omitió aceptaciones, una confirmación de asignación y un cierre. Se verificaron los reenvíos, la devolución tras un fallo al cosechar y la finalización correcta del intento posterior. Gradle terminó correctamente con `./gradlew test --offline`.

Las evidencias temporales están en `/tmp/protocolo-cosecha/`. Los registros `maiz/salida.log`, `trigo/salida.log` y `cebada/salida.log` corresponden a las duraciones originales. Los registros de `rapido/` contienen los tres ciclos acelerados por cultivo. `fallos/salida-final.log` contiene `FALLOS_Y_LIMITES_OK` y `recuperacion/salida-final.log` contiene `RECUPERACION_COMPLETA_OK`.
