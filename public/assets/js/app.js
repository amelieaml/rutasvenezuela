// Nucleo compartido para todas las vistas de RutasVenezuela

const DEFAULT_ACTORS = [
   {
      key: "vis-1",
      role: "Visitante",
      label: "Camila Mendoza · Visitante",
      idUsuario: 1,
      docIdentidadVis: "V-28111222",
   },
   {
      key: "guia-5",
      role: "Guia",
      label: "Guía LIC-101 (RTN-1001)",
      idUsuario: 5,
      codLicencia: "LIC-101",
      nroRegistro: "RTN-1001",
   },
   {
      key: "com-8",
      role: "Comercio",
      label: "Cafe Patrimonial El Centro C.A. · Comercio",
      idUsuario: 8,
      rifJ: "J-30123456-7",
   },
   {
      key: "inst-11",
      role: "Institucion",
      label: "Instituto del Patrimonio Cultural · Institución",
      idUsuario: 11,
      rifI: "G-20000111-1",
   },
   {
      key: "com-4",
      role: "Comercio",
      label: "Comercio Aliado",
      idUsuario: 4,
      rifJ: "J-30000001-1",
   },
];

const NAV_ITEMS = [
   { key: "inicio", label: "Inicio", href: "/index.html", roles: ["*"] },
   {
      key: "explorar-hitos",
      label: "Explorar hitos",
      href: "/views/explorar-hitos.html",
      roles: ["Visitante", "Guia", "Comercio"],
      group: "Exploración",
   },
   {
      key: "explorar",
      label: "Explorar rutas",
      href: "/views/explorar-rutas.html",
      roles: ["Visitante", "Guia", "Comercio"],
      group: "Exploración",
   },
   {
      key: "recomendador",
      label: "Recomendador",
      href: "/views/recomendador.html",
      roles: ["Visitante", "Guia"],
      group: "Exploración",
   },
   {
      key: "arma",
      label: "Arma tu ruta",
      href: "/views/arma-tu-ruta.html",
      roles: ["Visitante", "Guia"],
      group: "Exploración",
   },
   {
      key: "recorrido",
      label: "Mi recorrido",
      href: "/views/mi-recorrido.html",
      roles: ["Visitante", "Guia"],
      group: "Exploración",
   },
   {
      key: "visor-ra",
      label: "Visor RA",
      href: "/views/visor-ra.html",
      roles: ["Visitante", "Guia", "Institucion"],
      group: "Exploración",
   },
   {
      key: "directorio-guias",
      label: "Directorio de guías",
      href: "/views/directorio-guias.html",
      roles: ["*"],
      group: "Servicios",
   },
   {
      key: "experiencias",
      label: "Experiencias y promos",
      href: "/views/experiencias.html",
      roles: ["*"],
      group: "Servicios",
   },
   {
      key: "credenciales",
      label: "Credenciales digitales",
      href: "/views/credenciales.html",
      roles: ["*"],
      group: "Servicios",
   },
   {
      key: "evaluaciones",
      label: "Evaluaciones",
      href: "/views/evaluar-recorrido.html",
      roles: ["*"],
      group: "Servicios",
   },
   {
      key: "perfil-actores",
      label: "Perfiles e insignias",
      href: "/views/perfil-actores.html",
      roles: ["*"],
      group: "Servicios",
   },
   {
      key: "reportar",
      label: "Reportar novedad",
      href: "/views/reportar-incidencia.html",
      roles: ["Visitante", "Guia"],
   },
   {
      key: "gestion-inc",
      label: "Incidencias",
      href: "/views/gestion-incidencias.html",
      roles: ["Institucion"],
   },
   {
      key: "admin-hitos",
      label: "Gestión de hitos",
      href: "/views/admin-hitos.html",
      roles: ["Institucion"],
      group: "Administración",
   },
   {
      key: "admin-anclajes",
      label: "Anclajes de RA",
      href: "/views/admin-anclajes.html",
      roles: ["Institucion"],
      group: "Administración",
   },
   {
      key: "admin-territorio",
      label: "Territorio y categorías",
      href: "/views/admin-territorio.html",
      roles: ["Institucion"],
      group: "Administración",
   },
   {
      key: "admin-rutas",
      label: "Rutas oficiales",
      href: "/views/admin-rutas-fijas.html",
      roles: ["Institucion"],
      group: "Administración",
   },
   {
      key: "admin-vias",
      label: "Vías y transporte",
      href: "/views/admin-vias-paradas.html",
      roles: ["Institucion"],
      group: "Administración",
   },
   {
      key: "mapa-afluencia",
      label: "Mapa de afluencia",
      href: "/views/mapa-afluencia.html",
      roles: ["Institucion"],
      group: "Administración",
   },
   {
      key: "auditoria-seguridad",
      label: "Seguridad y auditoría",
      href: "/views/auditoria-seguridad.html",
      roles: ["Institucion"],
      group: "Administración",
   },
   {
      key: "reportes",
      label: "Reportes",
      href: "/views/reportes.html",
      roles: ["Institucion", "Comercio", "Guia"],
      group: "Reportes",
   },
];

function navItemsForActor(actor) {
   const role = (actor && actor.role) || "Visitante";
   return NAV_ITEMS.filter(
      (item) => item.roles.includes("*") || item.roles.includes(role),
   );
}

function renderNavLinks(items, activeKey) {
   const link = (it) =>
      `<a class="rv-nav-link ${it.key === activeKey ? "active" : ""}" href="${it.href}">${it.label}</a>`;
   const out = [];
   const done = new Set();
   items.forEach((it) => {
      if (!it.group) {
         out.push(link(it));
         return;
      }
      if (done.has(it.group)) return;
      done.add(it.group);
      const members = items.filter((x) => x.group === it.group);
      if (members.length === 1) {
         out.push(link(members[0]));
         return;
      }
      const active = members.some((m) => m.key === activeKey);
      out.push(`
        <div class="rv-nav-dd">
          <button type="button" class="rv-nav-link rv-nav-dd-btn ${active ? "active" : ""}" aria-haspopup="true" aria-expanded="false">${it.group} ▾</button>
          <div class="rv-nav-dd-menu">
            ${members
               .map(
                  (m) =>
                     `<a class="${m.key === activeKey ? "active" : ""}" href="${m.href}">${m.label}</a>`,
               )
               .join("")}
          </div>
        </div>`);
   });
   return out.join("");
}

function guardPage(allowedRoles) {
   if (!window.__rvAuthenticated) {
      window.location.replace("/views/login.html");
      return false;
   }
   const actor = getActiveActor();
   const role = (actor && actor.role) || "";
   if (allowedRoles && !allowedRoles.includes(role)) {
      const container = document.querySelector(".rv-container");
      if (container) {
         container.innerHTML = `
            <section class="rv-card" style="max-width:720px; margin:40px auto; text-align:center;">
              <h1 class="rv-card-title" style="font-size:1.6rem; margin-bottom:10px;">Acceso restringido</h1>
              <p style="color:var(--ink-muted); margin-bottom:18px;">Esta sección está disponible solo para: ${allowedRoles.join(", ")}.</p>
              <a class="btn btn-primary" href="/index.html">Ir al inicio</a>
            </section>`;
      }
      return false;
   }
   return true;
}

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
   return {
      key: "guest",
      role: "Visitante",
      label: "Invitado",
      idUsuario: 1,
      docIdentidadVis: "V-28111222",
   };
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
      search: '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>',
      edit: '<path d="M12 20h9"/><path d="M16.5 3.5a2.12 2.12 0 1 1 3 3L7 19l-4 1 1-4 12.5-12.5Z"/>',
      wrench: '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76 3.76Z"/>',
      alert: '<path d="M10.29 3.86 1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0Z"/><path d="M12 9v4"/><path d="M12 17h.01"/>',
      lock: '<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
      star: '<polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2" fill="currentColor"/>',
      starOutline: '<polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"/>',
   };
   const body = icons[name] || "";
   return `<svg class="rv-svg-icon" style="width:${size}px;height:${size}px;display:inline-block;vertical-align:-2px;" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${body}</svg>`;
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
   const isFormData = typeof FormData !== "undefined" && options.body instanceof FormData;
   const headers = { ...(options.headers || {}) };
   if (!isFormData && !headers["Content-Type"]) {
      headers["Content-Type"] = "application/json";
   }
   const config = { credentials: "same-origin", ...options, headers };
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
   if (["operativa", "operativo", "activa", "resuelto", "s", "canjeado", "disponible"].includes(e)) {
      return `<span class="badge badge-emerald">${escapeHtml(estado)}</span>`;
   }
   if (
      [
         "preliminar",
         "cierre parcial",
         "en mantenimiento",
         "en restauracion",
         "emitido",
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

function badgeEstadoCredencial(estado) {
   const e = (estado || "").toLowerCase();
   if (["canjeada", "canjeado"].includes(e)) {
      return `<span class="badge badge-emerald">${escapeHtml(estado)}</span>`;
   }
   if (["emitida", "emitido"].includes(e)) {
      return `<span class="badge badge-purple">${escapeHtml(estado)}</span>`;
   }
   if (["vencida", "vencido"].includes(e)) {
      return `<span class="badge badge-amber">${escapeHtml(estado)}</span>`;
   }
   return `<span class="badge badge-crimson">${escapeHtml(estado)}</span>`;
}

function renderStars(val) {
   const n = Math.max(0, Math.min(5, Math.round(Number(val) || 0)));
   return `<span style="display:inline-flex; gap:2px; align-items:center; color:#d99b26;" aria-label="${n} de 5">${rvIcon("star", 13).repeat(n)}${rvIcon("starOutline", 13).repeat(5 - n)}</span>`;
}

async function renderLayout(activeKey, onActorChange) {
   ensureFavicon();
   let isAuthenticated = false;
   try {
      const me = await apiFetch("/api/auth/me");
      if (me && me.authenticated && me.actor) {
         isAuthenticated = true;
         setActiveActor(me.actor);
      } else {
         localStorage.removeItem("rv_actor");
      }
   } catch (_) {}

   window.__rvAuthenticated = isAuthenticated;
   const publicKeys = new Set(["inicio", "login", "registro"]);
   if (!isAuthenticated && !publicKeys.has(activeKey)) {
      window.location.replace("/index.html");
      return;
   }

   const currentActor = getActiveActor();
   const items = isAuthenticated
      ? navItemsForActor(currentActor)
      : [{ key: "inicio", label: "Inicio", href: "/index.html" }];
   const roleLabel = (currentActor && currentActor.role) || "Usuario";
   const actorLabel = (currentActor && currentActor.label) || "Sesión activa";

   const authControlsHtml = isAuthenticated
      ? `
          <div class="rv-actor-box" title="${escapeHtml(actorLabel)}">
            <span class="rv-actor-name">${escapeHtml(actorLabel)}</span>
            <span class="rv-actor-role">${escapeHtml(roleLabel)} · Sesión activa</span>
          </div>
          <a href="/views/perfil-actores.html" class="btn btn-secondary btn-sm">Mi perfil</a>
          <button type="button" class="btn btn-secondary btn-sm" id="rv-logout-btn">Cerrar sesión</button>
        `
      : `
          <div class="rv-actor-box">
            <span class="rv-actor-name" style="color:var(--ink-muted);">Sin sesión abierta</span>
            <span class="rv-actor-role">Modo visitante invitado</span>
          </div>
          <a href="/views/login.html" class="btn btn-primary btn-sm">Iniciar sesión</a>
          <a href="/views/registro.html" class="btn btn-secondary btn-sm">Registrarse</a>
        `;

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
          ${renderNavLinks(items, activeKey)}
        </nav>
      </div>
      <div class="rv-nav-subbar">
        <div class="rv-nav-subbar-inner">
          <div class="rv-db-pill" id="rv-db-pill" title="Estado de la plataforma">
            <span class="rv-dot" id="rv-db-dot"></span>
            <span id="rv-db-label">Conectando...</span>
          </div>
          ${authControlsHtml}
        </div>
      </div>
    </header>
  `;

   const host = document.getElementById("rv-navbar-host");
   if (host) host.innerHTML = navHtml;

   const heroLoginBtn = document.getElementById("hero-login-btn");
   if (heroLoginBtn && isAuthenticated) {
      heroLoginBtn.style.display = "none";
   }

   document.querySelectorAll(".rv-nav-dd-btn").forEach((btn) => {
      btn.addEventListener("click", (ev) => {
         ev.stopPropagation();
         const dd = btn.parentElement;
         const open = !dd.classList.contains("open");
         document
            .querySelectorAll(".rv-nav-dd.open")
            .forEach((d) => d.classList.remove("open"));
         dd.classList.toggle("open", open);
         btn.setAttribute("aria-expanded", String(open));
      });
   });
   document.addEventListener("click", () => {
      document
         .querySelectorAll(".rv-nav-dd.open")
         .forEach((d) => d.classList.remove("open"));
   });

   const logout = document.getElementById("rv-logout-btn");
   if (logout) {
      logout.addEventListener("click", async () => {
         try {
            await apiFetch("/api/auth/logout", { method: "POST" });
         } catch (_) {}
         localStorage.removeItem("rv_actor");
         window.location.href = "/index.html";
      });
   }

   try {
      const health = await apiFetch("/api/health");
      const dot = document.getElementById("rv-db-dot");
      const label = document.getElementById("rv-db-label");
      if (health.connected) {
         if (dot) dot.classList.add("online");
         if (label) label.textContent = "En línea";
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
            label: `Guía ${g.codLicencia} (${g.zona || ""})`,
            idUsuario: g.idUsuario,
            codLicencia: g.codLicencia,
            nroRegistro: g.nroRegistro,
         }),
      );
      (actores.comercios || []).forEach((c) =>
         list.push({
            key: `com-${c.idUsuario}`,
            role: "Comercio",
            label: `${c.razonSocial} · Comercio`,
            idUsuario: c.idUsuario,
            rifJ: c.rifJ,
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
            key: `usr-${o.idUsuario}`,
            role: "Visitante",
            label: `Usuario (#${o.idUsuario})`,
            idUsuario: o.idUsuario,
         }),
      );

      if (list.length) {
         const select = document.getElementById("rv-actor-select");
         const current = getActiveActor();
         const matched = list.find((a) => a.key === current.key) || list[0];
         setActiveActor(matched);
         if (select) {
            select.dataset.synced = "1";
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
