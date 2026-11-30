// Nucleo compartido para todas las vistas de RutasVenezuela

const DEFAULT_ACTORS = [
   {
      key: "vis-1",
      role: "Visitante",
      label: "Juan González · Visitante",
      idUsuario: 1,
      docIdentidadVis: "V-20111222",
   },
   {
      key: "guia-2",
      role: "Guia",
      label: "Guía Certificado (LIC-001)",
      idUsuario: 2,
      codLicencia: "LIC-001",
      nroRegistro: "REG-001",
   },
   {
      key: "inst-3",
      role: "Institucion",
      label: "Institución Turística",
      idUsuario: 3,
      rifI: "G-20000001-1",
   },
   { key: "com-4", role: "Comercio", label: "Comercio Aliado", idUsuario: 4 },
];

const NAV_ITEMS = [
   { key: "inicio", label: "Inicio", href: "/index.html" },
   {
      key: "explorar",
      label: "Explorar rutas",
      href: "/views/explorar-rutas.html",
   },
   {
      key: "explorar-hitos",
      label: "Explorar hitos",
      href: "/views/explorar-hitos.html",
   },
   { key: "visor-ra", label: "Visor RA", href: "/views/visor-ra.html" },
   {
      key: "recomendador",
      label: "Recomendador",
      href: "/views/recomendador.html",
   },
   { key: "arma", label: "Arma tu ruta", href: "/views/arma-tu-ruta.html" },
   {
      key: "recorrido",
      label: "Mi recorrido",
      href: "/views/mi-recorrido.html",
   },
   {
      key: "reportar",
      label: "Reportar novedad",
      href: "/views/reportar-incidencia.html",
   },
   {
      key: "gestion-inc",
      label: "Incidencias",
      href: "/views/gestion-incidencias.html",
   },
   {
      key: "admin-hitos",
      label: "Gestión hitos",
      href: "/views/admin-hitos.html",
   },
   {
      key: "admin-anclajes",
      label: "Anclajes RA",
      href: "/views/admin-anclajes.html",
   },
   {
      key: "admin-territorio",
      label: "Territorio",
      href: "/views/admin-territorio.html",
   },
   {
      key: "admin-rutas",
      label: "Rutas oficiales",
      href: "/views/admin-rutas-fijas.html",
   },
   {
      key: "admin-vias",
      label: "Vías y transporte",
      href: "/views/admin-vias-paradas.html",
   },
   {
      key: "mapa-afluencia",
      label: "Mapa afluencia",
      href: "/views/mapa-afluencia.html",
   },
   {
      key: "reportes-m1",
      label: "Reportes M1",
      href: "/views/reportes-m1.html",
   },
];

function ensureFavicon() {
   if (!document.querySelector('link[rel="icon"]')) {
      const link = document.createElement("link");
      link.rel = "icon";
      link.type = "image/svg+xml";
      link.href = "/assets/favicon.svg";
      document.head.appendChild(link);
   }
}

function getActiveActor() {
   try {
      const saved = localStorage.getItem("rv_actor");
      if (saved) return JSON.parse(saved);
   } catch (_) {}
   return DEFAULT_ACTORS[0];
}

function setActiveActor(actor) {
   localStorage.setItem("rv_actor", JSON.stringify(actor));
}

function escapeHtml(value) {
   if (value === null || value === undefined) return "";
   return String(value)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
}

function qs(name) {
   return new URLSearchParams(window.location.search).get(name) || "";
}

function rvIcon(name, size = 14) {
   const icons = {
      timer: '<circle cx="12" cy="13" r="8"/><path d="M12 9v4l2.5 1.5"/><path d="M9 2h6"/>',
      pin: '<path d="M12 21s-6-5.33-6-11a6 6 0 1 1 12 0c0 5.67-6 11-6 11Z"/><circle cx="12" cy="10" r="2.2"/>',
      clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
      check: '<path d="M5 12.5 9.5 17 19 7"/>',
      up: '<path d="M12 19V5"/><path d="m5 12 7-7 7 7"/>',
      down: '<path d="M12 5v14"/><path d="m19 12-7 7-7-7"/>',
      close: '<path d="M18 6 6 18"/><path d="m6 6 12 12"/>',
   };
   const body = icons[name] || "";
   return `<svg class="rv-svg-icon" style="width:${size}px;height:${size}px;" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${body}</svg>`;
}

function routeDetailUrl(r) {
   const params = new URLSearchParams({
      nombreR: r.nombreR,
      nombreM: r.nombreM,
      nombreE: r.nombreE,
   });
   return `/views/detalle-ruta.html?${params.toString()}`;
}

function hitoDetailUrl(h) {
   const params = new URLSearchParams({
      nombreH: h.nombreH,
      nombreP: h.nombreP,
      nombreM: h.nombreM || h.nombreMH,
      nombreE: h.nombreE || h.nombreEH,
   });
   return `/views/detalle-hito.html?${params.toString()}`;
}

function showToast(message, type = "info") {
   let stack = document.getElementById("rv-toast-stack");
   if (!stack) {
      stack = document.createElement("div");
      stack.id = "rv-toast-stack";
      stack.className = "rv-toast-stack";
      document.body.appendChild(stack);
   }
   const toast = document.createElement("div");
   toast.className = `rv-toast ${type}`;
   toast.textContent = message;
   stack.appendChild(toast);
   setTimeout(() => toast.remove(), 4800);
}

async function apiFetch(url, options = {}) {
   const config = {
      headers: {
         "Content-Type": "application/json",
         ...(options.headers || {}),
      },
      ...options,
   };
   const res = await fetch(url, config);
   const data = await res.json().catch(() => ({}));
   if (!res.ok) {
      const msg = data.message || "No se pudo completar la operación.";
      throw new Error(msg);
   }
   return data;
}

function badgeEstadoOperativo(estado) {
   const e = (estado || "").toLowerCase();
   if (["operativa", "operativo", "activa", "resuelto", "s"].includes(e)) {
      return `<span class="badge badge-emerald">${escapeHtml(estado)}</span>`;
   }
   if (
      [
         "preliminar",
         "cierre parcial",
         "en mantenimiento",
         "en restauracion",
      ].includes(e)
   ) {
      return `<span class="badge badge-amber">${escapeHtml(estado)}</span>`;
   }
   if (["activo"].includes(e)) {
      return `<span class="badge badge-coral">${escapeHtml(estado)}</span>`;
   }
   return `<span class="badge badge-crimson">${escapeHtml(estado)}</span>`;
}

function badgeDificultad(d) {
   const v = (d || "").toLowerCase();
   if (v === "bajo") return '<span class="badge badge-emerald">Baja</span>';
   if (v === "medio") return '<span class="badge badge-amber">Media</span>';
   return '<span class="badge badge-crimson">Alta</span>';
}

function badgeSeveridad(s) {
   const v = (s || "").toLowerCase();
   if (v === "bajo") return '<span class="badge badge-neutral">Bajo</span>';
   if (v === "medio") return '<span class="badge badge-amber">Medio</span>';
   return '<span class="badge badge-crimson">Crítico</span>';
}

async function renderLayout(activeKey, onActorChange) {
   ensureFavicon();
   const currentActor = getActiveActor();

   const navHtml = `
    <header class="rv-navbar">
      <div class="rv-nav-inner">
        <a href="/index.html" class="rv-brand">
          <div class="rv-brand-mark">
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
              <circle cx="12" cy="12" r="10"/><polygon points="16.24 7.76 14.12 14.12 7.76 16.24 9.88 9.88 16.24 7.76"/>
            </svg>
          </div>
          <div class="rv-brand-text">
            <strong>RutasVenezuela</strong>
          </div>
        </a>
        <nav class="rv-nav-links">
          ${NAV_ITEMS.map(
             (item) =>
                `<a class="rv-nav-link ${item.key === activeKey ? "active" : ""}" href="${item.href}">${item.label}</a>`,
          ).join("")}
        </nav>
        <div class="rv-nav-right">
          <div class="rv-db-pill" id="rv-db-pill" title="Estado de la plataforma">
            <span class="rv-dot" id="rv-db-dot"></span>
            <span id="rv-db-label">Conectando...</span>
          </div>
          <select class="rv-actor-select" id="rv-actor-select" title="Cambiar perfil activo">
            ${DEFAULT_ACTORS.map(
               (a) =>
                  `<option value="${a.key}" ${a.key === currentActor.key ? "selected" : ""}>${a.label}</option>`,
            ).join("")}
          </select>
        </div>
      </div>
    </header>
  `;

   const host = document.getElementById("rv-navbar-host");
   if (host) host.innerHTML = navHtml;

   const select = document.getElementById("rv-actor-select");
   if (select) {
      select.addEventListener("change", () => {
         const chosen =
            DEFAULT_ACTORS.find((a) => a.key === select.value) ||
            DEFAULT_ACTORS[0];
         setActiveActor(chosen);
         showToast(`Sesión activa: ${chosen.label}`, "info");
         if (typeof onActorChange === "function") onActorChange(chosen);
      });
   }

   try {
      const health = await apiFetch("/api/health");
      const dot = document.getElementById("rv-db-dot");
      const label = document.getElementById("rv-db-label");
      if (health.connected) {
         if (dot) dot.classList.add("online");
         if (label) label.textContent = "En línea";
         syncRealActors();
      } else {
         if (dot) dot.classList.add("offline");
         if (label) label.textContent = "Sin conexión";
         showDbWarning(health.message);
      }
   } catch (err) {
      const dot = document.getElementById("rv-db-dot");
      const label = document.getElementById("rv-db-label");
      if (dot) dot.classList.add("offline");
      if (label) label.textContent = "Fuera de línea";
   }
}

async function syncRealActors() {
   try {
      const actores = await apiFetch("/api/catalogos/actores");
      const list = [];
      (actores.visitantes || []).forEach((v) =>
         list.push({
            key: `vis-${v.idUsuario}`,
            role: "Visitante",
            label: `${v.nombreCompleto} · Visitante`,
            idUsuario: v.idUsuario,
            docIdentidadVis: v.docIdentidad,
         }),
      );
      (actores.guias || []).forEach((g) =>
         list.push({
            key: `guia-${g.idUsuario}`,
            role: "Guia",
            label: `Guía ${g.codLicencia}`,
            idUsuario: g.idUsuario,
            codLicencia: g.codLicencia,
            nroRegistro: g.nroRegistro,
         }),
      );
      (actores.instituciones || []).forEach((i) =>
         list.push({
            key: `inst-${i.idUsuario}`,
            role: "Institucion",
            label: `${i.denomOf} · Institución`,
            idUsuario: i.idUsuario,
            rifI: i.rifI,
         }),
      );
      (actores.otros || []).forEach((o) =>
         list.push({
            key: `com-${o.idUsuario}`,
            role: "Comercio",
            label: `Comercio Aliado (#${o.idUsuario})`,
            idUsuario: o.idUsuario,
         }),
      );

      if (list.length) {
         const select = document.getElementById("rv-actor-select");
         const current = getActiveActor();
         const matched = list.find((a) => a.key === current.key) || list[0];
         setActiveActor(matched);
         if (select) {
            select.innerHTML = list
               .map(
                  (a) =>
                     `<option value="${a.key}" ${a.key === matched.key ? "selected" : ""}>${escapeHtml(a.label)}</option>`,
               )
               .join("");
            select.onchange = () => {
               const chosen =
                  list.find((a) => a.key === select.value) || list[0];
               setActiveActor(chosen);
               showToast(`Sesión activa: ${chosen.label}`, "info");
               window.location.reload();
            };
         }
      }
   } catch (_) {}
}

function showDbWarning(msg) {
   const container = document.querySelector(".rv-container");
   if (!container || document.getElementById("rv-db-warning")) return;
   const div = document.createElement("div");
   div.id = "rv-db-warning";
   div.className = "rv-alert rv-alert-warning";
   div.innerHTML = `
    <div>
      <strong>Conexión de datos pendiente:</strong> ${escapeHtml(msg || "Verifica las credenciales de acceso para ver la información en vivo.")}
    </div>
  `;
   container.prepend(div);
}
