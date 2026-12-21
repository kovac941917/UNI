% Step1_DrivenPatch.m
% FINAL PROJECT WET 2026-2027 - STEP 1: progetto della patch driven (inferiore)
% come antenna a se' stante.
%
% Direttiva (PDF progetto, par. 2.2): "Design and optimize the lower
% quarter-wavelength patch as a standalone antenna, targeting a resonance
% frequency close to the upper edge of the operating band."
%
% L'antenna di riferimento e' una STACKED FOLDED PATCH: due patch a lambda/4
% con parete di cortocircuito comune. La patch driven dello step 1 e' quindi
% una patch a lambda/4 cortocircuitata su un lato (folded patch / PIFA con
% parete di corto larga quanto la patch), NON una patch a lambda/2.
% In Antenna Toolbox questa geometria e' l'oggetto pifa con
% ShortPinWidth = Width (parete di corto su tutto il lato x = -L/2).
%
% Formule dalle dispense (WET_dispense.md):
%   - Lez. 27 (par. 87.2-87.4): eps_eff, DeltaL di Hammerstad, Rin(0).
%   - Lez. 30 (par. 90.6): patch lambda/4 = meta' della patch lambda/2 tagliata
%     sulla mezzeria (corto reale dove c'era il corto virtuale);
%     una sola slot radiante -> Rin(bordo) = 1/G_F ~ 2*Rin(lambda/2);
%     Rin(d) ~ Rin(bordo)*sin^2(beta*d) con d misurata DAL CORTO;
%     banda 0.5-1 %, direttivita' ~ 3 dB in meno del patch lambda/2.
%
% Richiede: Antenna Toolbox (+ RF Toolbox per rfplot/smithplot).

clear; close all; clc

%% 1) Specifiche (gruppo con fN = 2600 MHz, N = 6)
c  = 3e8;                      % velocita' della luce [m/s] (come negli appunti)
fN = 2.6e9;                    % frequenza centrale [Hz]
fL = 0.85*fN;                  % estremo inferiore banda (2.21 GHz)
fH = 1.15*fN;                  % estremo superiore banda (2.99 GHz)
lambda0 = c/fN;                % ~115.38 mm
Dmax_dim = 0.3*lambda0;        % vincolo L, W, H < 0.3*lambda0 (~34.6 mm), massa esclusa
Z0 = 50;                       % impedenza di riferimento [ohm]

% Obiettivo dello step 1: risonanza della sola driven vicina al bordo alto.
% Si punta poco sotto fH: l'aggiunta della parassita (step 2) carica la driven
% e tende a spostarne un po' la risonanza.
f1_target = 2.95e9;

fprintf('Banda: %.2f - %.2f GHz, vincolo dimensioni < %.1f mm\n', fL/1e9, fH/1e9, Dmax_dim*1e3);

%% 2) Materiale della patch driven: Trans-Tech D-450 (da catalogo)
epsr1     = 4.5;
tandelta1 = 0.0004;            % catalogo: < 0.0004 (si usa il massimo)
h1        = 1.524e-3;          % spessore [m]: ASSUNZIONE, da confermare sul catalogo

% Spessore massimo per non eccitare onde superficiali (modo TM0), al bordo alto
hMAX = 0.3*c/(2*pi*fH*sqrt(epsr1));            % ~2.26 mm
fprintf('h1 = %.3f mm (limite onde superficiali %.2f mm)\n', h1*1e3, hMAX*1e3);
assert(h1 < hMAX, 'Substrato troppo spesso: si eccitano onde superficiali');

%% 3) Larghezza W1
% Formula del patch lambda/2 (dispense Lez. 27) valutata alla frequenza di
% risonanza f1 della driven e con la permittivita' del D-450: ~30.7 mm,
% sotto il vincolo W < 0.3*lambda0 = 34.6 mm.
W1 = c/(2*f1_target)*sqrt(2/(epsr1+1));        % ~0.266*lambda0
assert(W1 < Dmax_dim, 'W1 oltre il vincolo dimensionale');

%% 4) Formule analitiche della patch lambda/4 (stima iniziale)
f1  = f1_target;
lambda1 = c/f1;
k1 = 2*pi/lambda1;

% Permittivita' efficace (Lez. 27)
epseff1 = (epsr1+1)/2 + (epsr1-1)/2*(1+12*h1/W1)^(-1/2);

% Allungamento di frangia (Hammerstad) su UN SOLO bordo aperto
DeltaL1 = 0.412*h1*(epseff1+0.3)*(W1/h1+0.264)/((epseff1-0.258)*(W1/h1+0.8));

% Patch lambda/4: L1 + DeltaL1 = lambda_g/4   (un solo bordo radiante)
L1 = c/(4*f1*sqrt(epseff1)) - DeltaL1;         % ~11.8 mm

% Conduttanza di una slot radiante e resistenza al bordo aperto (Lez. 30):
% Rin(lambda/4) = 1/G_F  (il patch lambda/2 aveva 1/(2 G_F))
GF  = W1/(120*lambda1)*(1-(k1*h1)^2/24);
Rr1 = 1/GF;                                    % ~400 ohm

% Posizione del feed misurata DAL CORTO: Rin(d) = Rr1*sin^2(beta*d)
beta1 = k1*sqrt(epseff1);
d1 = asin(sqrt(Z0/Rr1))/beta1;                 % ~2.9 mm: molto vicino al corto

% Altezza totale dello step 1 (solo h1)
H = h1;

fprintf('\n--- Stima analitica (f1 = %.3f GHz) ---\n', f1/1e9);
fprintf('eps_eff = %.3f, DeltaL = %.3f mm\n', epseff1, DeltaL1*1e3);
fprintf('L1 = %.2f mm, W1 = %.2f mm, H = %.3f mm\n', L1*1e3, W1*1e3, H*1e3);
fprintf('Rin(bordo) = %.0f ohm, feed a d1 = %.2f mm dal corto\n', Rr1, d1*1e3);

% Confronto con il patch lambda/2 delle foto (stessa frequenza e W):
L_half = c/(2*f1*sqrt(epseff1)) - 2*DeltaL1;
fprintf('(patch lambda/2 equivalente: L = %.2f mm -> la folded dimezza l''ingombro)\n', L_half*1e3);

%% 5) Modello full-wave: pifa con parete di corto su tutto il lato
% Piano di massa "grande abbastanza" da limitare gli effetti di bordo (par. 2.1).
% In pifa il substrato si estende quanto il piano di massa.
% Il vincolo dimensionale (< 0.3*lambda0) e' verificato sulla struttura radiante
% (patch, corto, dielettrico sotto la patch), non sulla scheda del modello.
% Lg = lambda0 e' un buon compromesso precisione/tempo; per la verifica finale
% si puo' portare a 1.5*lambda0.
Lg = lambda0;
Wg = lambda0;

D450 = dielectric('Name','TransTechD450','EpsilonR',epsr1,'LossTangent',tandelta1);

makeDriven = @(L,W,d) pifa( ...
    'Length',L, 'Width',W, 'Height',h1, ...
    'GroundPlaneLength',Lg, 'GroundPlaneWidth',Wg, ...
    'ShortPinWidth',W, ...                 % parete di corto lungo tutto il lato x = -L/2
    'FeedOffset',[-L/2 + d, 0], ...        % feed a distanza d dal corto
    'Substrate',D450, ...
    'Conductor',metal('Copper'));

% pifa rifiuta la mesh se il pin di alimentazione e' troppo vicino al corto
% ("Short pin and feed pin are too close to each other"). Il valore analitico d1
% e' molto piccolo: si cerca la minima distanza d >= d1 per cui la mesh e' valida.
meshEdge = lambda0/15;                     % lato massimo della mesh
d_ana = d1;
while ~canMesh(makeDriven(L1,W1,d1), meshEdge)
    d1 = d1 + 0.25e-3;
    if d1 > L1 - 1e-3
        error(['Nessuna distanza feed-corto valida: ridurre ShortPinWidth ' ...
               'o aumentare la mesh (meshEdge)']);
    end
end
if d1 > d_ana
    fprintf('Feed spostato da %.2f a %.2f mm dal corto (minima distanza meshabile)\n', d_ana*1e3, d1*1e3);
end

ant = makeDriven(L1,W1,d1);
figure; show(ant); title('Step 1 - patch driven \lambda/4 (stima analitica)')

figure; mesh(ant,'MaxEdgeLength',meshEdge);

%% 6) Prima simulazione: risonanza del modello analitico
% Banda d'analisi larga: la risonanza analitica puo' essere spostata di qualche %
% (probe, parete di corto, massa finita).
% NB: ogni frequenza e' una soluzione MoM con dielettrico: la funzione
% resonance fa una scansione grossa e poi una fine attorno al massimo.
fsweep = linspace(2.4e9,3.4e9,41);           % passo 25 MHz

[fres0, ~, Sa] = resonance(ant, fsweep, Z0);
fprintf('\nModello analitico: risonanza a %.3f GHz (target %.3f GHz)\n', fres0/1e9, f1_target/1e9);

figure; rfplot(Sa); hold on
xline([fL fH]/1e9,'--k'); xline(f1_target/1e9,':b'); yline(-10,':r'); hold off
title('|S_{11}| - patch driven, dimensioni analitiche')

%% 7) Ottimizzazione di L1: risonanza al target
% La risonanza di una patch lambda/4 scala circa come 1/(L+DeltaL):
% si corregge L1 in modo iterativo (metodo della secante, 2-4 simulazioni).
L_hist = L1;  f_hist = fres0;
Lcur = L1*(fres0/f1_target) + DeltaL1*(fres0/f1_target - 1);  % prima correzione proporzionale
for it = 1:4
    ant = makeDriven(Lcur,W1,d1);
    fcur = resonance(ant, fsweep, Z0);
    L_hist(end+1) = Lcur; f_hist(end+1) = fcur; %#ok<SAGROW>
    fprintf('  iter %d: L1 = %.3f mm -> f_res = %.4f GHz\n', it, Lcur*1e3, fcur/1e9);
    if abs(fcur-f1_target) < 5e6, break; end
    % secante sugli ultimi due punti (L, f)
    Lcur = L_hist(end) + (f1_target - f_hist(end)) * ...
           (L_hist(end)-L_hist(end-1)) / (f_hist(end)-f_hist(end-1));
end
L1opt = L_hist(end);
fprintf('L1 ottimizzata = %.3f mm (analitica %.3f mm)\n', L1opt*1e3, L1*1e3);

%% 8) Ottimizzazione del feed: adattamento a 50 ohm
% Rin cresce come sin^2 allontanandosi dal corto: si scansiona d intorno alla
% stima analitica e si sceglie il minimo di |S11| alla risonanza.
dvec = linspace(d1, min(L1opt-1e-3, max(2.2*d1, d1+4e-3)), 8);   % d1 = minimo meshabile
fnar = linspace(f1_target-0.075e9, f1_target+0.075e9, 31); % passo 5 MHz: risonanza ~1%
S11min = zeros(size(dvec)); fmin_d = zeros(size(dvec));
for k = 1:numel(dvec)
    ant = makeDriven(L1opt,W1,dvec(k));
    try
        Sk = sparameters(ant, fnar, Z0);
    catch ME
        fprintf('  d = %.2f mm: saltato (%s)\n', dvec(k)*1e3, ME.message);
        S11min(k) = NaN; fmin_d(k) = NaN;
        continue
    end
    s11 = 20*log10(abs(rfparam(Sk,1,1)));
    [S11min(k), i0] = min(s11);
    fmin_d(k) = fnar(i0);
    fprintf('  d = %.2f mm: |S11|min = %.1f dB a %.4f GHz\n', dvec(k)*1e3, S11min(k), fmin_d(k)/1e9);
end
[~, kbest] = min(S11min);
d1opt = dvec(kbest);

figure; yyaxis left; plot(dvec*1e3, S11min,'-o'); ylabel('|S_{11}|_{min} [dB]')
yyaxis right; plot(dvec*1e3, fmin_d/1e9,'-s'); ylabel('f del minimo [GHz]')
xlabel('distanza feed-corto d [mm]'); grid on
title('Scansione della posizione del feed')

% Lo spostamento del feed sposta leggermente la risonanza: ritocco finale di L1
ant = makeDriven(L1opt,W1,d1opt);
fchk = resonance(ant, fnar, Z0);
L1opt = (L1opt+DeltaL1)*(fchk/f1_target) - DeltaL1;
ant = makeDriven(L1opt,W1,d1opt);

%% 9) Caratterizzazione del progetto finale dello step 1 (par. 2.3)
ffin = [linspace(2.6e9,f1_target-0.1e9,15), linspace(f1_target-0.1e9+4e6,f1_target+0.1e9,51), ...
        linspace(f1_target+0.12e9,3.3e9,10)];   % fitto vicino alla risonanza
Sfin = sparameters(ant, ffin, Z0);
s11  = rfparam(Sfin,1,1);
s11dB = 20*log10(abs(s11));
Zin  = Z0*(1+s11)./(1-s11);

[s11best, ib] = min(s11dB);
f1fin = ffin(ib);
inBand = s11dB <= -10;
if any(inBand)
    fa = ffin(find(inBand,1,'first')); fb = ffin(find(inBand,1,'last'));
    FBW = (fb-fa)/f1fin;
else
    fa = NaN; fb = NaN; FBW = 0;
end

fprintf('\n=== STEP 1 - patch driven finale ===\n');
fprintf('L1 = %.2f mm, W1 = %.2f mm, h1 = %.3f mm, feed a %.2f mm dal corto\n', ...
    L1opt*1e3, W1*1e3, h1*1e3, d1opt*1e3);
fprintf('Risonanza f1 = %.3f GHz, |S11| = %.1f dB, Zin = %.1f %+.1fj ohm\n', ...
    f1fin/1e9, s11best, real(Zin(ib)), imag(Zin(ib)));
fprintf('Banda a -10 dB: %.3f-%.3f GHz -> FBW = %.2f %% (attesa 0.5-1 %%)\n', fa/1e9, fb/1e9, 100*FBW);
fprintf('Vincoli: L1/lambda0 = %.3f, W1/lambda0 = %.3f, H/lambda0 = %.3f (< 0.3)\n', ...
    L1opt/lambda0, W1/lambda0, h1/lambda0);

figure; plot(ffin/1e9, s11dB,'LineWidth',1.5); hold on
xline([fL fH]/1e9,'--k',{'f_L','f_H'}); yline(-10,':r'); hold off; grid on
xlabel('f [GHz]'); ylabel('|S_{11}| [dB]'); title('Step 1 - |S_{11}| patch driven')

figure; plot(ffin/1e9, real(Zin), ffin/1e9, imag(Zin),'LineWidth',1.5); grid on
legend('R_{in}','X_{in}'); xlabel('f [GHz]'); ylabel('Z_{in} [\Omega]')
title('Step 1 - impedenza d''ingresso')

figure; smithplot(Sfin); title('Step 1 - carta di Smith')

%% 10) Correnti, diagramma, guadagno realizzato ed efficienza alla risonanza
figure; current(ant, f1fin); title(sprintf('Correnti a %.3f GHz', f1fin/1e9))

figure; pattern(ant, f1fin); title('Guadagno 3D')
figure; patternElevation(ant, f1fin, 0);  title('Piano E (phi = 0)')
figure; patternElevation(ant, f1fin, 90); title('Piano H (phi = 90)')

% pattern restituisce la directivity; eta = Prad/Pin dall'efficiency.
% Guadagno realizzato broadside = D * eta_rad * (1 - |S11|^2)
fg = linspace(f1fin-0.1e9, f1fin+0.1e9, 9);
D0 = zeros(size(fg)); eta = zeros(size(fg)); Gr = zeros(size(fg));
for k = 1:numel(fg)
    D0(k)  = pattern(ant, fg(k), 0, 90);         % broadside (theta = 0)
    eta(k) = efficiency(ant, fg(k));
    s = rfparam(sparameters(ant, fg(k), Z0),1,1);
    Gr(k) = D0(k) + 10*log10(eta(k)) + 10*log10(1-abs(s)^2);
end
figure; plot(fg/1e9, D0,'-o', fg/1e9, Gr,'-s'); grid on
yyaxis right; plot(fg/1e9, 100*eta,'-^'); ylabel('\eta_{rad} [%]')
yyaxis left; ylabel('[dBi]'); xlabel('f [GHz]')
legend('Direttivita'' broadside','Guadagno realizzato broadside','Efficienza')
title('Step 1 - guadagno ed efficienza')

%% 11) Salvataggio per lo step 2
Step1 = struct('fN',fN,'fL',fL,'fH',fH,'f1',f1fin,'L1',L1opt,'W1',W1,'h1',h1, ...
    'd1',d1opt,'epsr1',epsr1,'tandelta1',tandelta1,'Lg',Lg,'Wg',Wg, ...
    'FBW',FBW,'S11min',s11best,'Zin',Zin(ib));
save('Step1_DrivenPatch.mat','Step1');
disp('Risultati salvati in Step1_DrivenPatch.mat (input per lo step 2)')

%% ------------------------------------------------------------------------
function [fres, ires, S] = resonance(ant, f, Z0)
% Frequenza di risonanza = massimo di Re{Zin} (risonanza parallela del modo
% lambda/4), indipendente dal fatto che il feed sia gia' adattato.
% Scansione grossa su f, poi scansione fine (passo ~3 MHz) attorno al massimo.
S   = sparameters(ant, f, Z0);
s11 = rfparam(S,1,1);
Z   = Z0*(1+s11)./(1-s11);
[~, ires] = max(real(Z));
df  = f(2)-f(1);
ff  = linspace(f(ires)-df, f(ires)+df, 2*round(df/3e6)+1);
s11f = rfparam(sparameters(ant, ff, Z0),1,1);
Zf  = Z0*(1+s11f)./(1-s11f);
[~, i2] = max(real(Zf));
fres = ff(i2);
end

function ok = canMesh(ant, edge)
% true se la mesh dell'antenna si genera senza errori (figura nascosta)
hf = figure('Visible','off');
try
    mesh(ant,'MaxEdgeLength',edge);
    ok = true;
catch
    ok = false;
end
if isvalid(hf), close(hf); end
end
