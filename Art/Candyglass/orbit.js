"use strict";
const root = document.documentElement, body = document.body;
const find = s => document.querySelector(s);
const tabs = [...document.querySelectorAll(".cl-tab")];
const send = value => window.webkit.messageHandlers.orbit.postMessage(value);
const sound = find(".cl-switch input");
const closeButton = find("#close");
const done = find("#actions button");
let current = null;
function select(index) {
    body.classList.toggle("other", index !== 0);
    find("#actions").style.display = index === 0 ? "flex" : "none";
}
closeButton.onclick = done.onclick = () => send("close");
sound.onchange = () => send(sound.checked ? "soundOn" : "soundOff");
for (const input of document.querySelectorAll("[name=lang]"))
    input.onchange = () => send(input.value);
// The SDK changes aria-selected for both keyboard and pointer activation.
new MutationObserver(() => {
    const index = tabs.findIndex(t => t.getAttribute("aria-selected") === "true");
    if (current?.kind === "settings" && index >= 0 && current.tab !== index) {
        current.tab = index;
        select(index);
        send(index);
    }
}).observe(find("ui-tabs-list"), {subtree:true, attributes:true, attributeFilter:["aria-selected"]});

window.renderOrbit = state => {
    const initial = !current;
    current = state;
    root.dataset.clTheme = state.theme;
    root.style.setProperty("--frame", state.edge + "px");
    body.classList.toggle("inactive", !state.active);
    body.classList.toggle("opaque", state.opaque || state.more);
    body.classList.toggle("more", state.more);
    if (state.kind === "settings") {
        const en = state.english !== false;
        root.lang = en ? "en" : "pt-BR";
        const title = en ? "Settings" : "Configurações";
        find("h2").textContent = title;
        find("ui-tabs-list").setAttribute("aria-label", title);
        closeButton.title = closeButton.ariaLabel = en ? "Close" : "Fechar";
        const names = en ? ["General","Navigation","Files","Platforms","Themes"] : ["Geral","Navegação","Arquivos","Plataformas","Temas"];
        tabs.forEach((tab,i) => {if(tab.textContent !== names[i]) tab.textContent = names[i]});
        find("#language").textContent = en ? "Language" : "Idioma";
        find(".cl-switch span").textContent = en ? "Interface sounds" : "Sons da interface";
        find(en ? '[value="en"]' : '[value="pt"]').checked = true;
        sound.checked = state.sound;
        done.textContent = en ? "Done" : "Concluído";
        select(state.tab);
        if (tabs[state.tab].getAttribute("aria-selected") !== "true") tabs[state.tab].click();
    } else {
        if (initial) {
            body.classList.add(state.kind);
            find(".cl-bar").replaceChildren();
            find(".cl-plate").replaceChildren();
            if (state.kind === "main") {
                find(".cl-case").append(document.createElement("footer"));
                const panel = document.createElement("div");
                panel.className = "cl-tabpanel";
                find(".cl-plate").append(panel);
            }
        }
        root.style.setProperty("--orbit-lamp", state.lamp + "px");
        body.classList.toggle("nohead", !state.header);
        root.style.setProperty("--head", state.header - (state.kind === "main" ? state.edge : 0) + "px");
        root.style.setProperty("--bottom", 38 - state.edge * .75 + "px");
    }
    body.classList.add("ready");
    window.dispatchEvent(new Event("resize"));
};
