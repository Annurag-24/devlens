# System Architecture

**Version:** 1.0
**Date:** 2024-12-07

---

## 1. High-Level Architecture

DevLens consists of three independently versioned components that communicate over a local WebSocket connection:

```mermaid
graph TB
    subgraph Mobile Device
        MA[Mobile App]
        SDK[DevLens SDK]
        MA --> SDK
    end

    subgraph Transport
        WS[WebSocket\nlocalhost:8765]
    end

    subgraph Desktop Application
        TP[Transport Layer]
        EP[Event Processor]
        ST[Session Store\nSQLite]
        UI[Feature UI Modules]
        TP --> EP
        EP --> ST
        EP --> UI
    end

    SDK <-->|JSON Events| WS
    WS <--> TP
```

---

## 2. Component Responsibilities

### 2.1 Desktop Application (`apps/desktop`)

The desktop app is built with Flutter targeting macOS and Windows. It is responsible for:

- Hosting the WebSocket server on `localhost:8765` (configurable)
- Receiving and routing events to the appropriate module
- Persisting session data to SQLite
- Presenting inspector UI through feature modules
- Managing device pairing and authentication

The desktop app never connects outward — it only listens for inbound connections from the SDK.

### 2.2 Mobile SDK (`sdks/flutter`, `sdks/ios`, `sdks/android`)

Each platform SDK is a lightweight library that:

- Connects to the desktop app's WebSocket server
- Intercepts platform-specific telemetry (HTTP, logs, DB queries, performance counters)
- Serializes events using the shared protocol envelope
- Transmits events over WebSocket
- Handles reconnection and backpressure

SDKs must not modify production app behavior. They must be excluded from release builds by default.

### 2.3 Protocol (`packages/devlens_protocol`)

The protocol package defines the event envelope and serialization contract shared between the desktop app and all SDKs. It is a plain Dart package with no Flutter dependency — usable in any Dart environment.

---

## 3. Transport Architecture

```mermaid
sequenceDiagram
    participant SDK as Mobile SDK
    participant WS as WebSocket
    participant Desktop as Desktop App

    SDK->>WS: Connect
    WS->>Desktop: onConnect
    Desktop->>WS: Send: session.hello {sessionId, protocolVersion}
    WS->>SDK: Receive: session.hello
    SDK->>WS: Send: session.ack {deviceId, sdkVersion}
    WS->>Desktop: Receive: session.ack

    loop Event stream
        SDK->>WS: Send: EventEnvelope (network, logs, perf, ...)
        WS->>Desktop: Receive and route to module
    end

    SDK->>WS: Disconnect / Close
    WS->>Desktop: onDisconnect
```

The WebSocket server is started when the desktop app launches. Each connected device gets its own session context.

---

## 4. Desktop Application Structure

```
apps/desktop/lib/
  main.dart                    # Entry point: logger init, ProviderScope
  app.dart                     # MaterialApp.router setup
  core/
    config/app_config.dart     # Static app-wide constants
    theme/                     # AppTheme, DevLensColorExtension, tokens
    navigation/                # GoRouter configuration and routes
    logging/app_logger.dart    # Logging initialization
    error/error_boundary.dart  # Top-level error handling
  features/
    shell/                     # Navigation shell: sidebar + content panel
    dashboard/                 # Connection status and device list
    settings/                  # Application settings
    network/                   # Network inspector (future)
    logs/                      # Log viewer (future)
    database/                  # Database inspector (future)
    performance/               # Performance monitor (future)
    device/                    # Device inspector (future)
    timeline/                  # Session timeline (future)
    sessions/                  # Session management (future)
```

Each feature follows a presentation / domain / data boundary:

```
features/<name>/
  presentation/     # Widgets, screens, state providers
  domain/           # Business logic, models, use cases
  data/             # Repository implementations, DTOs
```

---

## 5. Storage Architecture

DevLens uses SQLite via Drift for local persistence.

```mermaid
graph LR
    Events[Incoming Events] --> EventStore[Event Store\nSQLite]
    EventStore --> SessionIndex[Session Index]
    EventStore --> ModuleTable[Per-module Tables\nnetwork_requests, log_entries, etc.]
```

Sessions are stored indefinitely until the user deletes them. Each session has:
- A session record with device metadata and timestamps
- Module-specific tables for events (network requests, log entries, DB queries, etc.)

The storage layer is accessed only through repository interfaces, never directly from presentation code.

---

## 6. Plugin Architecture

The plugin system (v2) will allow community-contributed inspector modules.

```mermaid
graph TB
    Core[DevLens Core] --> PluginAPI[Plugin API Contract\ndevlens_plugin_api]
    PluginAPI --> P1[Network Plugin]
    PluginAPI --> P2[Logs Plugin]
    PluginAPI --> P3[Community Plugin]
```

A plugin provides:
- An `EventModule` identifier
- An event handler that processes `EventEnvelope` objects
- A Flutter widget that renders the inspector UI
- Optional SDK-side interceptor instructions

Built-in modules (network, logs, database, performance, device) are implemented as first-party plugins against the same API, ensuring the plugin contract is usable by the community.

---

## 7. Dependency Boundaries

| Layer | May depend on | May not depend on |
|-------|---------------|-------------------|
| `devlens_protocol` | Dart core only | Flutter, platform packages |
| `core/` | `devlens_protocol` | Flutter UI |
| `features/*/domain` | `devlens_protocol`, domain models | Flutter widgets, Riverpod |
| `features/*/data` | `devlens_protocol`, `core/` | Flutter widgets |
| `features/*/presentation` | domain, data, Riverpod | Other features' internals |
| `apps/desktop` | All of the above | External SDKs |

No circular dependencies are permitted between features.

---

## 8. Data Flow Diagram

```mermaid
flowchart LR
    subgraph Mobile
        A[App Code] --> I[SDK Interceptor]
        I --> S[Serializer]
        S --> WC[WS Client]
    end

    WC -->|JSON over WebSocket| WS[WS Server]

    subgraph Desktop
        WS --> R[Event Router]
        R --> NI[Network Module]
        R --> LI[Logs Module]
        R --> DI[DB Module]
        R --> PI[Perf Module]
        R --> TL[Timeline]
        NI & LI & DI & PI --> DB[(SQLite)]
        DB --> UI[Feature UIs]
    end
```
