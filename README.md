![Chat App: lista de usuarios, conversación en modo claro y conversación en modo oscuro](docs/portada.jpg)

# Chat App

App móvil de mensajería en tiempo real, hecha con Flutter y Firebase. Permite crear una cuenta, conversar con otras personas y bloquear o reportar a quien moleste.

[Demo](#demo) · [Qué puedes hacer](#qué-puedes-hacer) · [Cómo funciona](#cómo-funciona) · [Ejecutar el proyecto](#ejecutar-el-proyecto) · [Créditos](#créditos)

## Demo

<p align="center">
  <img src="docs/demo.gif" width="560" alt="Dos teléfonos: una persona inicia sesión, abre un chat y los mensajes aparecen al instante en ambas pantallas">
</p>

Los usuarios y los mensajes de las imágenes son inventados.

## Qué puedes hacer

| Entrar con tu correo | Elegir con quién hablar | Conversar en tiempo real |
|:---:|:---:|:---:|
| <img src="docs/acceso.png" width="230" alt="Inicio de sesión con correo y contraseña"> | <img src="docs/lista.png" width="230" alt="Lista de usuarios registrados"> | <img src="docs/chat.png" width="230" alt="Conversación entre dos personas en modo claro"> |
| **Reportar o bloquear** | **Gestionar bloqueos** | **Cambiar los ajustes** |
| <img src="docs/opciones.png" width="230" alt="Opciones de un mensaje: reportar, bloquear o cancelar"> | <img src="docs/bloqueados.png" width="230" alt="Lista de usuarios bloqueados"> | <img src="docs/ajustes.png" width="230" alt="Ajustes en modo oscuro: tema, usuarios bloqueados y eliminar cuenta"> |

- **Reportar o bloquear.** Mantén pulsado un mensaje recibido. Al bloquear a alguien, deja de aparecer en tu lista.
- **Desbloquear.** Toca a la persona en la lista de bloqueados.
- **Cambiar de tema.** Elige entre modo claro y oscuro.
- **Eliminar tu cuenta.** Confirma con tu contraseña y se borran tu perfil, tu acceso y los mensajes que enviaste.

## Cómo funciona

Cada pareja de usuarios comparte una sala. Su identificador une los dos ID en orden alfabético, así que siempre es el mismo sin importar quién escriba primero.

```mermaid
sequenceDiagram
    actor A as Lucía
    participant F as Cloud Firestore
    actor B as Marcos

    A->>F: Abre el chat y escucha la sala
    B->>F: Abre el chat y escucha la misma sala
    A->>F: Guarda un mensaje
    F-->>A: Lista de mensajes actualizada
    F-->>B: Lista de mensajes actualizada
```

La pantalla se actualiza sola con `StreamBuilder`, que redibuja la conversación cada vez que Firestore avisa de un cambio. El código está en [`chat_service.dart`](lib/services/chat/chat_service.dart) y [`chat_page.dart`](lib/pages/chat_page.dart).

### Datos en Firestore

| Ruta | Contenido |
|---|---|
| `Users/{uid}` | ID y correo de cada persona |
| `Users/{uid}/BlockedUsers/{uid}` | Personas que ha bloqueado |
| `chat_rooms/{uid_uid}/messages/{id}` | Texto, remitente, destinatario y fecha de cada mensaje |
| `Reports/{id}` | Mensaje reportado, su autor y quién lo reportó |

## Tecnologías

| Área | Tecnología |
|---|---|
| Interfaz | Flutter y Dart |
| Estado del tema | Provider |
| Cuentas | Firebase Authentication |
| Mensajes y perfiles | Cloud Firestore |

```text
lib/
├── components/   Burbujas, botones, campos y menú lateral
├── models/       Mensaje
├── pages/        Pantallas
├── services/     Autenticación y chat
└── themes/       Temas claro y oscuro
```

## Ejecutar el proyecto

Necesitas Flutter con Dart 3.4.1 o posterior, un dispositivo con Android 6.0 (API 23) o superior y un proyecto de Firebase. La configuración de Firebase no está en el repositorio, así que debes generar la tuya. Si prefieres verlo paso a paso, hay un [video de la configuración](https://youtu.be/KGpmUqhtrkI).

1. Clona el proyecto e instala las dependencias:

   ```bash
   git clone https://github.com/nazarethcr11/ChatAppFlutter.git
   cd ChatAppFlutter
   flutter pub get
   ```

2. En la [consola de Firebase](https://console.firebase.google.com), crea un proyecto, activa **Authentication** con correo y contraseña, y crea una base de datos de **Firestore** en modo de producción.

3. Genera `google-services.json` y `firebase_options.dart`. Elige Android como plataforma y `com.example.chat_app` como nombre del paquete:

   ```bash
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

4. Copia las [reglas de seguridad](#reglas-de-seguridad) en **Firestore → Reglas** y publícalas.

5. Conecta un dispositivo e inicia la app:

   ```bash
   flutter run
   ```

Para probar el chat necesitas dos cuentas, cada una en un dispositivo o emulador.

> [!NOTE]
> El proyecto es de 2024 y usa Gradle 7.6. Con una versión reciente de Flutter puede que tengas que actualizar la carpeta `android/`.

### Reglas de seguridad

Con estas reglas, cada conversación solo la leen sus dos participantes y nadie puede escribir en nombre de otra persona.

<details>
<summary><strong>Ver las reglas</strong></summary>

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Perfil: lo ve quien haya iniciado sesión y solo lo cambia su dueño
    match /Users/{uid} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == uid;

      match /BlockedUsers/{blockedId} {
        allow read, write: if request.auth.uid == uid;
      }
    }

    // Mensajes: solo las dos personas de la sala
    match /chat_rooms/{roomId}/messages/{messageId} {
      allow read: if request.auth.uid in roomId.split('_');
      allow create: if request.auth.uid in roomId.split('_')
                    && request.resource.data.senderID == request.auth.uid;
      allow delete: if resource.data.senderID == request.auth.uid;
    }

    // Reportes: se envían, pero no se leen desde la app
    match /Reports/{reportId} {
      allow create: if request.resource.data.reportedBy == request.auth.uid;
    }
  }
}
```

</details>

## Limitaciones

- Bloquear a alguien lo oculta de tu lista, pero no le impide seguir enviando mensajes.
- Al eliminar tu cuenta se conservan los mensajes que enviaste a personas que ya habían borrado la suya.
- Todavía no hay pruebas automatizadas propias.

## Próximos pasos

- Notificaciones de mensajes nuevos.
- Indicador de mensajes sin leer.
- Resolver las limitaciones anteriores.

## Créditos

Gracias a mitchkoko por sus tutoriales de Flutter.

Hecho por [Silene Casma](https://github.com/nazarethcr11).
