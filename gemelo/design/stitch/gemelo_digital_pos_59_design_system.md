---
name: "Gemelo Digital POS #59"
description: "Sistema de diseño sobrio, técnico y de alto contraste para el panel de auditoría lógica en Prolog del punto de venta #59 en Tijuana."
---

## Overview

**Gemelo Digital — Punto de venta #59** es un panel de auditoría lógica pensado para proyectarse en exposición y leerse con claridad en celular. Su estética es **sobria, técnica y de alto contraste**, inspirada en instrumentos de inspección y bitácoras contables: superficies blancas nítidas sobre un lienzo gris muy claro, acento en azul petróleo (`#0F4C5C`), jerarquía tipográfica tabular y codificación semántica estricta donde **ningún estado ni tipo de conocimiento depende solo del color** (siempre se combinan color, icono y etiqueta textual).

Incluye soporte completo para **modo claro** (predeterminado en sala iluminada) y **modo oscuro** (profundo y sin halación, nunca `#000000` puro).

## Colors

La paleta parte del azul petróleo (`#0F4C5C`) como color de marca y foco interactivo, acompañado de neutros fríos para las superficies de lectura y seis familias semánticas de alto contraste:

- **Sabido (gris azulado):** hechos registrados y eventos verificados.
- **Inferido (azul):** conclusiones deducidas por reglas Prolog.
- **No se sabe / Duda (violeta, borde punteado):** ausencia de evidencia resoluble.
- **Correcto (verde):** decisiones confirmadas («Ocurrida», «Cuadra», «Procede», «Tasa cierta»).
- **Advertencia / Riesgo (ámbar):** alertas operativas o decisiones descartadas («No ocurrida», «No procede», «Tasa inferida»).
- **Crítico (rojo):** anomalías graves o descuadres («No cuadra», «Historia imposible», «Captura sospechosa»).

```yaml
colors:
  petroleo: "#0F4C5C"
  light:
    primary: "#003441"
    on-primary: "#FFFFFF"
    primary-container: "#0F4C5C"
    on-primary-container: "#FFFFFF"
    secondary: "#4E6168"
    on-secondary: "#FFFFFF"
    secondary-container: "#CFE3EB"
    on-secondary-container: "#192A30"
    tertiary: "#482700"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#FFEEE0"
    on-tertiary-container: "#492901"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#690005"
    background: "#F3F4F5"
    on-background: "#191C1D"
    surface: "#F3F4F5"
    surface-dim: "#D9DADB"
    surface-bright: "#FFFFFF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F9F9FA"
    surface-container: "#EDEEEF"
    surface-container-high: "#E7E8E9"
    surface-container-highest: "#E1E2E4"
    on-surface: "#191C1D"
    surface-variant: "#DCE4E7"
    on-surface-variant: "#40484B"
    outline: "#70787C"
    outline-variant: "#C0C8CB"
    inverse-surface: "#2E3132"
    inverse-on-surface: "#F0F1F2"
    inverse-primary: "#9ACEE1"
    sabido: "#475569"
    on-sabido: "#FFFFFF"
    sabido-container: "#E2E8F0"
    on-sabido-container: "#1E293B"
    inferido: "#1D4ED8"
    on-inferido: "#FFFFFF"
    inferido-container: "#DBEAFE"
    on-inferido-container: "#1E3A8A"
    duda: "#6D28D9"
    on-duda: "#FFFFFF"
    duda-container: "#EDE9FE"
    on-duda-container: "#4C1D95"
    correcto: "#15803D"
    on-correcto: "#FFFFFF"
    correcto-container: "#DCFCE7"
    on-correcto-container: "#14532D"
    advertencia: "#B45309"
    on-advertencia: "#FFFFFF"
    advertencia-container: "#FEF3C7"
    on-advertencia-container: "#78350F"
    critico: "#BA1A1A"
    on-critico: "#FFFFFF"
    critico-container: "#FFDAD6"
    on-critico-container: "#690005"
  dark:
    primary: "#9ACEE1"
    on-primary: "#003542"
    primary-container: "#0F4C5C"
    on-primary-container: "#DCF5FF"
    secondary: "#B6CAD2"
    on-secondary: "#21333A"
    secondary-container: "#394C53"
    on-secondary-container: "#E0F4FD"
    tertiary: "#F3BC87"
    on-tertiary: "#492901"
    tertiary-container: "#623D13"
    on-tertiary-container: "#FFDCBE"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#111415"
    on-background: "#E1E2E4"
    surface: "#111415"
    surface-dim: "#0C0F10"
    surface-bright: "#37393B"
    surface-container-lowest: "#191C1D"
    surface-container-low: "#1D2021"
    surface-container: "#242728"
    surface-container-high: "#2E3132"
    surface-container-highest: "#37393B"
    on-surface: "#E1E2E4"
    surface-variant: "#40484B"
    on-surface-variant: "#C0C8CB"
    outline: "#8A9295"
    outline-variant: "#40484B"
    inverse-surface: "#E1E2E4"
    inverse-on-surface: "#191C1D"
    inverse-primary: "#0F4C5C"
    sabido: "#94A3B8"
    on-sabido: "#0F172A"
    sabido-container: "#334155"
    on-sabido-container: "#F1F5F9"
    inferido: "#93C5FD"
    on-inferido: "#1E3A8A"
    inferido-container: "#1E3A8A"
    on-inferido-container: "#DBEAFE"
    duda: "#C4B5FD"
    on-duda: "#2E1065"
    duda-container: "#4C1D95"
    on-duda-container: "#EDE9FE"
    correcto: "#86EFAC"
    on-correcto: "#052E16"
    correcto-container: "#14532D"
    on-correcto-container: "#DCFCE7"
    advertencia: "#FCD34D"
    on-advertencia: "#451A03"
    advertencia-container: "#78350F"
    on-advertencia-container: "#FEF3C7"
    critico: "#FFB4AB"
    on-critico: "#690005"
    critico-container: "#93000A"
    on-critico-container: "#FFDAD6"
```

## Typography

Se emplea **Red Hat Text** para encabezados técnicos y cifras destacadas, **Instrument Sans** para lectura de auditoría y tablas, y **Source Code Pro** para identificadores de tickets, turnos, reglas Prolog y consultas lógicas. Todo monto, minuto, porcentaje y tipo de cambio utiliza `tabular-nums` para alinear columnas verticalmente.

```yaml
typography:
  display-lg:
    fontFamily: "Red Hat Text"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Red Hat Text"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Red Hat Text"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Red Hat Text"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: 0px
  title-lg:
    fontFamily: "Red Hat Text"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  label-md:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  mono-md:
    fontFamily: "Source Code Pro"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Source Code Pro"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Cuadrícula fluida de **12 columnas** con ancho máximo de `1280px` en escritorio (proyección) y **1 columna** en móvil (`390px`), con navegación superior fija en escritorio y barra inferior con iconos en celular. Escala estricta de `4px` / `8px`.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 24px
  gutter-xl: 32px
  section: 32px
  page-margin: 16px
```

## Elevation & Depth

Jerarquía basada en **capas tonales y bordes nítidos de 1px** (`outline-variant`), sin sombras pesadas ni desenfoques (`backdrop-blur`), para garantizar legibilidad perfecta en proyectores. Los elementos de tipo «No se sabe» utilizan siempre borde punteado (`border-dashed border-2`).

## Shapes

Esquinas técnicas moderadas que comunican precisión documental sin rigidez excesiva.

```yaml
rounded:
  sm: 4px
  DEFAULT: 8px
  md: 10px
  lg: 12px
  xl: 16px
  full: 9999px
```

## Motion & Micro-interaction

Transiciones breves y mecánicas sin animaciones decorativas ni bucles.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
```

## Voice & Content Strategy

- **Tono:** Técnico, directo, imparcial y de auditoría mexicana. Sin adornos ni mensajes promocionales.
- **Formato de moneda:** `$1,234.56` para MXN y `US$12.00` para USD. Nunca se suman MXN y USD entre sí. Tipo de cambio siempre con 4 decimales (`18.5500 MXN/USD`).
- **Reloj del gemelo:** Los instantes del modelo se muestran siempre en formato `día 2, 00:35`.
- **Regla de arquitectura:** La interfaz es de solo lectura e inspección; nunca incluye formularios de cobro ni cálculos en el navegador.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Table** → `@components/table.html` — `table-standard`, `table-interactive`, `table-selectable`
