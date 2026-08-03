#version 460 core
#include <flutter/runtime_effect.glsl>

// ---------------------------------------------------------------------------
// Liquid Glass — shader di rifrazione (resa iOS 26)
// ---------------------------------------------------------------------------
// Perche' uno shader e non solo un blur.
//
// `.ultraThinMaterial` di UIKit e' un materiale del 2021: sfocatura piu'
// velo. Il Liquid Glass di iOS 26 e' un'altra cosa: il vetro ha SPESSORE,
// quindi ai bordi PIEGA quello che c'e' dietro (rifrazione), lo scompone
// leggermente nei colori (dispersione, come il bordo di una lente vera) e
// riflette una luce speculare sul filo. Nessuna combinazione di
// BackdropFilter e gradienti puo' produrre quell'effetto, perche' serve
// spostare i pixel dello sfondo, non solo sfocarli e velarli.
//
// Questo file gira sulla GPU attraverso Impeller: lo stesso sorgente,
// compilato allo stesso modo, su iOS e su Android. E' per questo che lo
// shader e' l'unica strada per un risultato IDENTICO sulle due
// piattaforme: non dipende da materiali di sistema, che su Android non
// esistono.
//
// L'ordine delle uniform e' un contratto con il Dart: i setFloat usano
// indici progressivi in QUEST'ORDINE. Aggiungendo una uniform in mezzo va
// aggiornato anche l'ordine dei setFloat.
// ---------------------------------------------------------------------------

precision highp float;

uniform vec2 uSize;         // 0,1  dimensione della lastra in px logici
uniform float uRadius;      // 2    raggio degli angoli (capsula: h/2)
uniform float uLensCenter;  // 3    centro X della lente attiva
uniform float uLensW;       // 4    larghezza della lente
uniform float uLensH;       // 5    altezza della lente
uniform float uRefraction;  // 6    quanta luce viene piegata dal bordo
uniform float uSaturation;  // 7    saturazione dello sfondo
uniform float uDark;        // 8    1.0 in tema scuro, 0.0 in chiaro
uniform float uDispersion;  // 9    scomposizione cromatica sul filo (px)
uniform float uHighlight;   // 10   intensita' della luce speculare (0..1.4)
uniform float uLensBlend;   // 11   quanto la lente e' "materializzata" (0..1)

// Con ImageFilter.shader questo sampler riceve automaticamente cio' che
// sta DIETRO il widget: e' lo sfondo che andiamo a piegare.
uniform sampler2D uBackdrop;

out vec4 fragColor;

// Distanza firmata da un rettangolo con angoli tondi: negativa dentro,
// positiva fuori, zero sul bordo. Descrive la forma in modo continuo, cosi'
// da poterne calcolare la pendenza.
float sdRoundRect(vec2 p, vec2 halfSize, float r) {
  vec2 q = abs(p) - halfSize + r;
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

// La normale del vetro: la direzione in cui "scende" il bordo, ricavata
// dalla pendenza della distanza firmata. Decide da che parte viene deviata
// la luce.
vec2 sdNormal(vec2 p, vec2 halfSize, float r) {
  float e = 1.0;
  float dx = sdRoundRect(p + vec2(e, 0.0), halfSize, r) -
             sdRoundRect(p - vec2(e, 0.0), halfSize, r);
  float dy = sdRoundRect(p + vec2(0.0, e), halfSize, r) -
             sdRoundRect(p - vec2(0.0, e), halfSize, r);
  return normalize(vec2(dx, dy) + 1e-6);
}

vec3 satura(vec3 c, float amount) {
  // Pesi Rec. 709: la luminanza percepita non e' la media dei canali, il
  // verde pesa sei volte il blu. Usare la media sbianca i verdi.
  float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
  return mix(vec3(l), c, amount);
}

vec3 campiona(vec2 p, vec2 offset, float dispersione) {
  // Dispersione: rosso e blu non vengono deviati della stessa quantita',
  // esattamente come sul filo di una lente. Su iOS 26 e' appena percepibile
  // ma e' cio' che distingue il vetro dal semplice blur: senza, il bordo
  // sembra plastica smerigliata.
  vec2 dir = offset;
  float len = length(dir);
  if (len > 0.0001) dir /= len;
  vec2 disp = dir * dispersione;

  vec2 uvR = clamp((p + offset + disp) / uSize, vec2(0.0), vec2(1.0));
  vec2 uvG = clamp((p + offset) / uSize, vec2(0.0), vec2(1.0));
  vec2 uvB = clamp((p + offset - disp) / uSize, vec2(0.0), vec2(1.0));

  return vec3(
    texture(uBackdrop, uvR).r,
    texture(uBackdrop, uvG).g,
    texture(uBackdrop, uvB).b
  );
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 centro = uSize * 0.5;
  vec2 mezzi = centro;
  vec2 local = p - centro;

  // ---- 1. rifrazione del bordo della lastra --------------------------
  float d = sdRoundRect(local, mezzi, uRadius);
  vec2 n = sdNormal(local, mezzi, uRadius);

  // Lo spessore del vetro si sente solo vicino al filo: la deviazione
  // cresce avvicinandosi al bordo e si annulla al centro. La curva imita
  // il profilo smussato della lastra; l'esponente 2.4 (invece di 2) e' la
  // ginocchiata piu' stretta che ha iOS 26: il centro resta pulito e tutta
  // la deformazione si concentra negli ultimi pixel.
  float bordo = 1.0 - clamp(-d / max(uRadius, 1.0), 0.0, 1.0);
  float profilo = pow(bordo, 2.4);
  vec2 offset = n * (profilo * uRefraction);
  float dispersione = profilo * uDispersion;

  // ---- 2. lente della voce attiva ------------------------------------
  // E' la parte "liquida": una bolla di vetro piu' spesso che scorre sulla
  // barra e ingrandisce cio' che ha sotto, come una goccia d'acqua.
  vec2 lensLocal = local - vec2(uLensCenter - centro.x, 0.0);
  vec2 lensMezzi = vec2(uLensW, uLensH) * 0.5;
  float lensR = min(lensMezzi.x, lensMezzi.y);
  float ld = sdRoundRect(lensLocal, lensMezzi, lensR);
  float lensMask = (1.0 - smoothstep(-6.0, 2.0, ld)) * clamp(uLensBlend, 0.0, 1.0);
  float lensRim = 0.0;

  if (lensMask > 0.001) {
    vec2 ln = sdNormal(lensLocal, lensMezzi, lensR);
    float le = 1.0 - clamp(-ld / max(lensR, 1.0), 0.0, 1.0);
    float lp = pow(le, 2.2);
    // Deviazione verso l'esterno sul filo della goccia, piu' un leggero
    // ingrandimento al centro.
    offset += ln * (lp * uRefraction * 1.6 * lensMask);
    offset -= lensLocal * (0.05 * (1.0 - le) * lensMask);
    dispersione += lp * uDispersion * 1.3 * lensMask;
    vec2 luce = normalize(vec2(-0.35, -1.0));
    lensRim = pow(clamp(dot(ln, luce), 0.0, 1.0), 2.0) * le * lensMask;
  }

  // ---- 3. campionamento dello sfondo piegato -------------------------
  vec3 col = satura(campiona(p, offset, dispersione), uSaturation);

  // ---- 4. luce speculare sul filo ------------------------------------
  // La luce arriva da sopra-sinistra, come nel materiale Apple: il filo si
  // accende dove la normale guarda verso la luce. In iOS 26 il riflesso
  // non e' uniforme: c'e' un colpo di luce stretto sul filo superiore e un
  // ritorno piu' morbido su quello inferiore.
  vec2 luce = normalize(vec2(-0.35, -1.0));
  float rim = pow(clamp(dot(n, luce), 0.0, 1.0), 2.0) * bordo;
  float rimBasso = pow(clamp(dot(n, -luce), 0.0, 1.0), 3.0) * bordo * 0.45;

  // In scuro la luce e' piu' contenuta: al buio un filo bianco pieno
  // sembra un contorno disegnato, non un riflesso.
  float guadagno = mix(0.30, 0.16, uDark) * clamp(uHighlight, 0.0, 1.4);
  col += vec3(rim + rimBasso + lensRim * 0.9) * guadagno;

  // Ombra interna appena sotto il filo: da' spessore alla lastra. Senza
  // questa il vetro sembra un adesivo appoggiato sopra.
  float interna = smoothstep(0.0, 3.0, -d) * (1.0 - bordo);
  col *= mix(1.0, 0.985, interna);

  fragColor = vec4(col, 1.0);
}
