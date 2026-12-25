% Step1_Step2_StackedPatch.m
% FINAL PROJECT WET 2026-2027 - STEP 1 + STEP 2 in un solo script:
%   PARTE A: patch driven (inferiore) come antenna a se' stante;
%   PARTE B: stacked folded patch completa (driven + parassita).
%
% ATTENZIONE: le due parti usano misure DIVERSE della patch inferiore.
%   - Da sola (parte A):      L1 ~ 10.1 mm, feed a  4 mm dal corto -> f1 ~ 2.95 GHz
%   - Con la parassita (B):   L1 = 15.1 mm, feed a 12 mm dal corto
% La parassita carica la driven, quindi L1 e feed vanno ritoccati insieme a L2.
% Usare le misure della parte B nella sola patch driven NON funziona.
%
% Formule dalle dispense (WET_dispense.md):
%   - Lez. 27 (par. 87.2-87.4): eps_eff, DeltaL di Hammerstad, Rin(0).
%   - Lez. 30 (par. 90.6): patch lambda/4 = meta' della patch lambda/2 tagliata
%     sulla mezzeria; una sola slot radiante -> Rin(bordo) = 1/G_F;
%     Rin(d) ~ Rin(bordo)*sin^2(beta*d) con d misurata DAL CORTO.

clear; close all; clc

%% ===================== PARTE A - STEP 1: PATCH DRIVEN =====================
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

%% 2) Materiale della patch driven: Rogers TMM 4
%epsr1    = 2.64; % RO4725JXR
epsr1    = 4.5; % TMM 4
tandelta = 0.0020; % TMM 4 (datasheet, 10 GHz)
%h1= 3.81e-3;           % spessore standard TMM 4 [m]
%h1 = 1.542e-3
h1 = 5e-3;
% Spessore massimo per non eccitare onde superficiali (modo TM0), al bordo alto
hMAX = 0.3*c/(2*pi*fH*sqrt(epsr1));            % ~2.26 mm
fprintf('h1 = %.3f mm (limite onde superficiali %.2f mm)\n', h1*1e3, hMAX*1e3);
if h1 >= hMAX, warning('h1 oltre il limite onde superficiali'); end  % superato di proposito per avere banda

%% 3) Larghezza W1
% NOTA: la formula del patch lambda/2, W = c/(2 f0) sqrt(2/(eps_r+1)) ~ 43.3 mm,
% VIOLA il vincolo W < 0.3*lambda0 = 34.6 mm. Si sceglie quindi W1 a mano
% (dispense Lez. 27: "W si puo' scegliere anche per vincoli di ingombro"),
% lasciando margine alla parassita (W2 ~ W1) dello step 2.
W1 = 32e-3;                                    % ~0.29*lambda0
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
L1 = c/(4*f1*sqrt(epseff1)) - DeltaL1;         

% Conduttanza di una slot radiante e resistenza al bordo aperto (Lez. 30):
% Rin(lambda/4) = 1/G_F  (il patch lambda/2 aveva 1/(2 G_F))
GF  = W1/(120*lambda1)*(1-(k1*h1)^2/24);
Rr1 = 1/GF;                                    % ~370 ohm

% Posizione del feed misurata DAL CORTO: Rin(d) = Rr1*sin^2(beta*d)
beta1 = k1*sqrt(epseff1);
d1 = max(asin(sqrt(Z0/Rr1))/beta1, 4e-3);  % minimo 4 mm: sotto, pifa rifiuta il feed (troppo vicino al corto)

% Altezza totale dello step 1 (solo h1)
H = h1;

fprintf('\n--- Stima analitica (f1 = %.3f GHz) ---\n', f1/1e9);
fprintf('eps_eff = %.3f, DeltaL = %.3f mm\n', epseff1, DeltaL1*1e3);
fprintf('L1 = %.2f mm, W1 = %.2f mm, H = %.3f mm\n', L1*1e3, W1*1e3, H*1e3);
fprintf('Rin(bordo) = %.0f ohm, feed a d1 = %.2f mm dal corto\n', Rr1, d1*1e3);

% Confronto con il patch lambda/2 delle foto (stessa frequenza e W):
L_half = c/(2*f1*sqrt(epseff1)) - 2*DeltaL1;
fprintf('(patch lambda/2 equivalente: L = %.2f mm -> la folded dimezza l''ingombro)\n', L_half*1e3);
%% 5) Antenna
% Massa ridotta a 55 mm per velocizzare: con lambda0 (~115 mm) gli elementi della
% mesh sono ~4 volte di piu'. Per la verifica finale: Lmassa = lambda0.
Lmassa = 55e-3;                        % Lato della massa [m]
lato   = lambda0/28;                   % Lato massimo della mesh (~4.1 mm)

Patch = pifa;
Patch.Length            = L1;
Patch.Width             = W1;
Patch.Height            = h1;
Patch.GroundPlaneLength = Lmassa;
Patch.GroundPlaneWidth  = Lmassa;
Patch.ShortPinWidth     = W1;          % Corto su tutto il lato x = -L/2
Patch.FeedOffset        = [-L1/2 + d1, 0];
Patch.Substrate = dielectric('Name', 'TMM4', 'EpsilonR', epsr1, ...
                             'LossTangent', tandelta, 'Thickness', h1);
Patch.Conductor = metal('Copper');

figure; show(Patch);
figure; mesh(Patch, 'MaxEdgeLength', lato);

% Stessa patch, con L, W e feed variabili (usata nelle sezioni 7 e 8)
makeDriven = @(L,W,d) creaPatch(L, W, h1, d, epsr1, tandelta, Lmassa, lato);

%% 6) Prima simulazione: risonanza del modello analitico
% Scansione grossa: passo 50 MHz
f_grossa = (2.4:0.05:3.4)*1e9;
S        = sparameters(Patch, f_grossa, Z0);
S11g     = 20*log10(abs(rfparam(S, 1, 1)));
[~, k]   = min(S11g);

% Scansione fine attorno al minimo: passo 10 MHz
f_fine       = f_grossa(k) + (-40:10:40)*1e6;
S            = sparameters(Patch, f_fine, Z0);
S11f         = 20*log10(abs(rfparam(S, 1, 1)));
[S11min, k]  = min(S11f);
fres0        = f_fine(k);

fprintf('\nRisonanza a %.3f GHz (target %.3f GHz), S11 = %.1f dB\n', ...
        fres0/1e9, f1_target/1e9, S11min);

figure; plot(f_grossa/1e9, S11g(:), 'o-'); hold on
plot(f_fine/1e9, S11f(:), 'LineWidth', 1.5);
xline([fL fH]/1e9, '--k'); xline(f1_target/1e9, ':b'); yline(-10, ':r');
hold off; grid on
xlabel('Frequenza [GHz]'); ylabel('|S_{11}| [dB]');
title('|S_{11}| - patch driven, dimensioni analitiche')

%% 7) Ottimizzazione di L1: risonanza al target
% La risonanza di una patch lambda/4 scala circa come 1/(L+DeltaL):
% prima correzione proporzionale, poi metodo della secante.
epseff  = (epsr1+1)/2 + (epsr1-1)/2/sqrt(1 + 12*h1/W1);
DeltaL1 = 0.412*h1*(epseff+0.3)*(W1/h1+0.264)/((epseff-0.258)*(W1/h1+0.8));

f_scan  = f1_target + (-300:50:300)*1e6;       % Scansione grossa [Hz]

L_hist = L1;  f_hist = fres0;  S_hist = S11min;
r      = fres0/f1_target;
Lcur   = L1*r + DeltaL1*(r - 1);

for it = 1:4
    if abs(f_hist(end) - f1_target) <= 12e6, break; end   % passo fine: 10 MHz

    ant = makeDriven(Lcur, W1, d1);
    [fcur, Scur] = resonance(ant, f_scan, Z0);
    L_hist(end+1) = Lcur;  f_hist(end+1) = fcur;  S_hist(end+1) = Scur; %#ok<SAGROW>
    fprintf('  iter %d: L1 = %.3f mm -> f_res = %.4f GHz, S11 = %.1f dB\n', ...
            it, Lcur*1e3, fcur/1e9, Scur);

    df = f_hist(end) - f_hist(end-1);
    if df == 0, break; end                     % Evita la divisione per zero
    Lcur = L_hist(end) + (f1_target - f_hist(end)) * ...
           (L_hist(end) - L_hist(end-1)) / df;
end

[~, k] = min(abs(f_hist - f1_target));         % Tiene la prova migliore
L1opt  = L_hist(k);
fprintf('L1 ottimizzata = %.3f mm (iniziale %.3f mm), f_res = %.3f GHz, S11 = %.1f dB\n', ...
        L1opt*1e3, L1*1e3, f_hist(k)/1e9, S_hist(k));
%% 8) Ottimizzazione del feed: adattamento a 50 ohm
% Rin cresce come sin^2 allontanandosi dal corto: si scansiona d intorno alla
% stima analitica e si sceglie il minimo di |S11| alla risonanza.
dvec = linspace(4e-3, min(L1opt-2.5e-3, 2.2*d1), 6);  % oltre, il feed esce dalla geometria pifa
fnar = linspace(2.75e9, 3.45e9, 21);            % passo 35 MHz: feed induttivo, minimo spostato in alto
S11min = zeros(size(dvec)); fmin_d = zeros(size(dvec));
for k = 1:numel(dvec)
    ant = makeDriven(L1opt,W1,dvec(k));
    Sk = sparameters(ant, fnar, Z0);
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
ffin = [linspace(2.6e9,f1_target-0.15e9,5), linspace(f1_target-0.14e9,f1_target+0.15e9,30), ...
        linspace(f1_target+0.2e9,3.3e9,4)];     % passo 10 MHz vicino alla risonanza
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
fprintf('Banda a -10 dB: %.3f-%.3f GHz -> FBW = %.2f %% (h1 spesso: piu'' dello 0.5-1 %% delle dispense)\n', fa/1e9, fb/1e9, 100*FBW);
fprintf('Vincoli: L1/lambda0 = %.3f, W1/lambda0 = %.3f, H/lambda0 = %.3f (< 0.3)\n', ...
    L1opt/lambda0, W1/lambda0, h1/lambda0);

figure; plot(ffin/1e9, s11dB,'LineWidth',1.5); hold on
xline([fL fH]/1e9,'--k',{'f_L','f_H'}); yline(-10,':r'); hold off; grid on
xlabel('f [GHz]'); ylabel('|S_{11}| [dB]'); title('Step 1 - |S_{11}| patch driven')

figure; plot(ffin/1e9, real(Zin), ffin/1e9, imag(Zin),'LineWidth',1.5); grid on
legend('R_{in}','X_{in}'); xlabel('f [GHz]'); ylabel('Z_{in} [\Omega]')
title('Step 1 - impedenza d''ingresso')

figure; smithplot(Sfin); title('Step 1 - carta di Smith')

%% 10) Guadagno realizzato della sola driven
GrA = pattern(ant, f1fin, 0, 90, 'Type','realizedgain');   % broadside (theta = 0), perdite e disadattamento inclusi
fprintf('Guadagno realizzato broadside a %.3f GHz: %.2f dBi\n', f1fin/1e9, GrA);

%% ================= PARTE B - STEP 2: STACKED FOLDED PATCH =================
%% 11) Materiale della parassita: ROHACELL 71 HF
epsr2     = 1.07;
tandelta2 = 0.0002;
h2        = 7.4e-3;            % DA CONFERMARE a catalogo (eventuale taglio) [m]
Htot      = h1 + h2;

%% 12) Stima analitica della parassita
% Patch lambda/4 su due strati in serie: eps_r equivalente, poi stesse formule
% della driven. La formula vede UNA patch isolata: non prevede l'accoppiamento.
f2_target = 2.30e9;                            % vicino al bordo basso della banda
W2 = 34e-3;
epsrEq  = Htot/(h1/epsr1 + h2/epsr2);
epseff2 = (epsrEq+1)/2 + (epsrEq-1)/2*(1+12*Htot/W2)^(-1/2);
DeltaL2 = 0.412*Htot*(epseff2+0.3)*(W2/Htot+0.264)/((epseff2-0.258)*(W2/Htot+0.8));
L2an = c/(4*f2_target*sqrt(epseff2)) - DeltaL2;
fprintf('\n--- Parassita, stima analitica (f2 = %.2f GHz) ---\n', f2_target/1e9);
fprintf('eps_r equivalente = %.3f, eps_eff = %.3f, DeltaL = %.2f mm, L2 = %.2f mm\n', ...
    epsrEq, epseff2, DeltaL2*1e3, L2an*1e3);

%% 13) Misure finali dell'antenna completa
% Ottenute ottimizzando INSIEME L1, L2, h2, feed e massa (FDTD + correzione MATLAB).
L1s = 15.1e-3;                 % driven, ritoccata per l'accoppiamento
L2s = 18.3e-3;                 % parassita
Ws  = W2;                      % stessa larghezza: parete di corto comune
ds  = 12.0e-3;                 % feed misurato DAL CORTO
Lgs = 50.3e-3;  Wgs = 36e-3;   % massa (esclusa dal vincolo dimensionale)
wf  = 2e-3;                    % striscia di feed: equivale a un pin da ~1 mm di diametro

assert(max([L1s L2s Ws Htot]) < Dmax_dim, 'Vincolo dimensionale violato');
assert(ds < L1s, 'Il feed deve stare sotto la patch driven');

fprintf('\n             sola driven   antenna completa\n');
fprintf('L1   [mm]      %6.2f        %6.2f\n', L1opt*1e3, L1s*1e3);
fprintf('W    [mm]      %6.2f        %6.2f\n', W1*1e3, Ws*1e3);
fprintf('feed [mm]      %6.2f        %6.2f\n', d1opt*1e3, ds*1e3);
fprintf('L2   [mm]         -          %6.2f  (formula %.2f)\n', L2s*1e3, L2an*1e3);

%% 14) Modello full-wave: customAntenna con dielettrico largo quanto la driven
% pifa e pcbStack estendono il dielettrico a tutta la massa: qui non vanno bene.
% La schiuma e' sostituita da aria: includendola MATLAB da' |S11| > 0 dB
% (impossibile). Nel FDTD questa sostituzione sposta |S11| max di ~0.1 dB.
% NB: il TMM4 del catalogo MATLAB ha eps_r = 4.7 (valore "design" Rogers).
%
% In alcune mesh il solver ignora il dielettrico senza avvisare. Si riconosce
% da Rin a 100 MHz: ~5.7-6.0 uohm se il TMM4 e' visto, ~0.8 uohm nel vuoto.
% Si prova quindi una mesh dopo l'altra finche' il controllo e' superato.
Rmin = 5.6e-6;                 % sotto, il TMM4 e' visto solo in parte (soglia tarata su QUESTE misure)
for lato = [2.3 2.4 2.5 2.7 3.0]*1e-3
    antS = makeStacked(L1s,L2s,Ws,h1,h2,ds,Lgs,Wgs,wf,lato);
    Rlf = real(impedance(antS, 0.1e9));
    fprintf('mesh %.1f mm: Rin(100 MHz) = %.2f uohm\n', lato*1e3, Rlf*1e6);
    if Rlf > Rmin, break; end
end
assert(Rlf > Rmin, 'Nessuna mesh valida: il dielettrico viene ignorato');

figure; show(antS); title('Step 2 - stacked folded patch')
figure; mesh(antS);

%% 15) |S11|, impedenza e guadagno realizzato in banda
fst = sort([2.0e9:0.05e9:3.2e9, fL, fH]);
Sst = sparameters(antS, fst, Z0);
s11s   = rfparam(Sst,1,1).';     % riga, come fst
s11sdB = 20*log10(abs(s11s));
Zins   = Z0*(1+s11s)./(1-s11s);
Grs = zeros(size(fst));
for k = 1:numel(fst)
    Grs(k) = pattern(antS, fst(k), 0, 90, 'Type','realizedgain');
end

%% 16) Riferimento: curve blu del simulatore FDTD (stesse misure, con schiuma)
fref = (2.0:0.05:3.2)*1e9;
s11_45 = [-3.6 -4.8 -6.3 -8.2 -10.6 -13.7 -18.1 -25.3 -34.5 -24.1 -19.8 -17.6 -16.5 ...
    -16.0 -16.0 -16.5 -17.4 -18.0 -17.2 -14.7 -11.8 -9.1 -6.9 -5.1 -3.7]; % eps_r = 4.5
s11_47 = [-4.0 -5.3 -7.0 -9.0 -11.7 -15.1 -19.8 -26.4 -26.7 -22.0 -19.2 -17.8 -17.2 ...
    -17.3 -18.1 -20.0 -23.0 -24.0 -19.1 -14.4 -10.8 -8.1 -6.0 -4.4 -3.2]; % eps_r = 4.7
Gr_45  = [0.95 1.76 2.41 2.89 3.23 3.44 3.55 3.58 3.56 3.49 3.41 3.31 3.20 ...
    3.11 3.02 2.94 2.86 2.78 2.68 2.54 2.32 1.99 1.52 0.89 0.10];
Gr_47  = [1.21 1.98 2.58 3.02 3.31 3.49 3.57 3.58 3.55 3.48 3.39 3.30 3.22 ...
    3.13 3.06 2.99 2.92 2.84 2.72 2.53 2.25 1.84 1.27 0.53 -0.35];

figure; plot(fref/1e9, s11_45,'Color',[0.34 0.71 0.91],'LineWidth',1.5); hold on
plot(fref/1e9, s11_47,'Color',[0 0.45 0.70],'LineWidth',1.5)
plot(fst/1e9, s11sdB,'Color',[0.84 0.37 0],'LineWidth',1.5)
xline([fL fH]/1e9,'--k',{'f_L','f_H'}); yline(-10,':r'); hold off; grid on; ylim([-35 0])
legend('FDTD, \epsilon_r = 4.5','FDTD, \epsilon_r = 4.7','MATLAB, \epsilon_r = 4.7','Location','southeast')
xlabel('f [GHz]'); ylabel('|S_{11}| [dB]'); title('Step 2 - |S_{11}|, MATLAB e FDTD')

figure; plot(fref/1e9, Gr_45,'Color',[0.34 0.71 0.91],'LineWidth',1.5); hold on
plot(fref/1e9, Gr_47,'Color',[0 0.45 0.70],'LineWidth',1.5)
plot(fst/1e9, Grs,'Color',[0.84 0.37 0],'LineWidth',1.5)
xline([fL fH]/1e9,'--k',{'f_L','f_H'}); yline(3,':r'); hold off; grid on
legend('FDTD, \epsilon_r = 4.5','FDTD, \epsilon_r = 4.7','MATLAB, \epsilon_r = 4.7','Location','south')
xlabel('f [GHz]'); ylabel('Guadagno realizzato [dBi]'); title('Step 2 - guadagno realizzato broadside')

%% 17) Verifica delle specifiche
[FBWs, fas, fbs, S11max, Gmedio] = specifiche(fst, s11sdB, Grs, fL, fH, fN);
[FBWr, far, fbr, S11r,   Gr]     = specifiche(fref, s11_47, Gr_47, fL, fH, fN);
Fmerito = (FBWs/0.30)*(10^(Gmedio/10)/1.995);
esito = {'NO','SI'};

fprintf('\n=== STEP 2 - stacked folded patch ===\n');
fprintf('                          MATLAB     FDTD 4.7   richiesto\n');
fprintf('|S11| max in banda [dB]   %6.2f     %6.2f     <= -10   %s\n', S11max, S11r, esito{1+(S11max<=-10)});
fprintf('Guadagno medio [dBi]      %6.2f     %6.2f     >= 3     %s\n', Gmedio, Gr, esito{1+(Gmedio>=3)});
fprintf('FBW a -10 dB [%%]          %6.1f     %6.1f     >= 30    %s\n', 100*FBWs, 100*FBWr, esito{1+(FBWs>=0.30)});
fprintf('Banda a -10 dB [GHz]    %.3f-%.3f  %.3f-%.3f\n', fas/1e9, fbs/1e9, far/1e9, fbr/1e9);
fprintf('Figura di merito F = %.2f (MATLAB)\n', Fmerito);
inB  = fst >= fL-1 & fst <= fH+1;
dS11 = s11sdB(inB) - interp1(fref, s11_47, fst(inB));
dG   = Grs(inB)    - interp1(fref, Gr_47,  fst(inB));
fprintf('Scarto MATLAB-FDTD in banda: |S11| medio %+.1f dB (max %.1f), guadagno max %.2f dB\n', ...
    mean(dS11), max(abs(dS11)), max(abs(dG)));

%% 18) Impedenza, carta di Smith e diagrammi a fN
figure; plot(fst/1e9, real(Zins), fst/1e9, imag(Zins),'LineWidth',1.5); grid on
legend('R_{in}','X_{in}'); xlabel('f [GHz]'); ylabel('Z_{in} [\Omega]')
title('Step 2 - impedenza d''ingresso')

figure; smithplot(Sst); title('Step 2 - carta di Smith')

figure; pattern(antS, fN); title('Guadagno 3D a f_N')
figure; patternElevation(antS, fN, 0);  title('Piano E (phi = 0)')
figure; patternElevation(antS, fN, 90); title('Piano H (phi = 90)')

%% 19) Salvataggio
Step1 = struct('f1',f1fin,'L1',L1opt,'W1',W1,'h1',h1,'d1',d1opt,'epsr1',epsr1, ...
    'tandelta1',tandelta,'FBW',FBW,'S11min',s11best,'Zin',Zin(ib));
Step2 = struct('L1',L1s,'L2',L2s,'W',Ws,'h1',h1,'h2',h2,'d',ds,'Lg',Lgs,'Wg',Wgs, ...
    'f',fst,'S11dB',s11sdB,'Gr',Grs,'S11max',S11max,'Gmedio',Gmedio,'FBW',FBWs);
save('Step1_Step2_StackedPatch.mat','Step1','Step2');
disp('Risultati salvati in Step1_Step2_StackedPatch.mat')

%% ------------------------------------------------------------------------
function Patch = creaPatch(L, W, h, d, er, td, Lmassa, lato)
% Patch driven della sezione 5, con mesh gia' impostata: quella automatica di
% pifa, qui, da' una risonanza falsa (~2.0 GHz).
Patch = pifa;
Patch.Length            = L;
Patch.Width             = W;
Patch.Height            = h;
Patch.GroundPlaneLength = Lmassa;
Patch.GroundPlaneWidth  = Lmassa;
Patch.ShortPinWidth     = W;           % Corto su tutto il lato x = -L/2
Patch.FeedOffset        = [-L/2 + d, 0];
Patch.Substrate = dielectric('Name', 'TMM4', 'EpsilonR', er, ...
                             'LossTangent', td, 'Thickness', h);
Patch.Conductor = metal('Copper');
Patch = meshed(Patch, lato);
end

function ant = meshed(ant, edge)
[~] = mesh(ant,'MaxEdgeLength',edge);
end

function [fres, S11min] = resonance(ant, f, Z0)
% Frequenza di risonanza = minimo di |S11| (miglior adattamento a Z0). Con h1
% spesso il feed e' induttivo e il picco di Re{Zin} cade ~0.2 GHz piu' in basso.
% Scansione grossa su f, poi scansione fine (passo ~10 MHz) attorno al minimo.
S   = sparameters(ant, f, Z0);
s11 = rfparam(S,1,1);
[~, ires] = min(abs(s11));
df  = f(2)-f(1);
ff  = linspace(f(ires)-df, f(ires)+df, 2*round(df/10e6)+1);
s11f = rfparam(sparameters(ant, ff, Z0),1,1);
[s11m, i2] = min(abs(s11f));
fres   = ff(i2);
S11min = 20*log10(s11m);
end

function ant = makeStacked(L1, L2, W, h1, h2, d, Lg, Wg, wf, edge)
% Stacked folded patch: corto comune in x = 0, bordi aperti in x = L1 e x = L2.
H = h1 + h2;
m = piano(Lg,Wg,L2/2,0) + piano(L1,W,L1/2,h1);          % massa + driven
m = m + piano(L2,W,L2/2,H);                             % parassita
m = m + parete(h1,W,0,h1/2);                            % corto, tratto inferiore
m = m + parete(h2,W,0,h1+h2/2);                         % corto, tratto superiore
aria = shape.Box('Length',Lg,'Width',Wg,'Height',H,'Dielectric','Air');   % chiude il volume
[~] = translate(aria,[L2/2 0 H/2]);
tmm4 = shape.Box('Length',L1,'Width',W,'Height',h1,'Dielectric','TMM4');
[~] = translate(tmm4,[L1/2 0 h1/2]);
ant = customAntenna('Shape', addSubstrate(m, add(aria,tmm4)));
[~] = createFeed(ant, [d 0 0], 1, 'FeedShape', parete(h1,wf,d,h1/2));
[~] = mesh(ant,'MaxEdgeLength',edge);
end

function r = piano(L, W, x, z)
% Rettangolo metallico orizzontale centrato in (x,0,z)
r = shape.Rectangle('Length',L,'Width',W);
[~] = translate(r,[x 0 z]);
end

function r = parete(h, W, x, z)
% Rettangolo metallico verticale (piano yz) centrato in (x,0,z)
r = shape.Rectangle('Length',h,'Width',W);
[~] = rotateY(r,90);
[~] = translate(r,[x 0 z]);
end

function [FBW, fa, fb, S11max, Gm] = specifiche(f, s, g, fL, fH, fN)
% Banda a -10 dB attorno a fN, |S11| massimo e guadagno medio (LINEARE) in banda
ff = linspace(f(1), f(end), 2401);
si = interp1(f, s, ff);  gi = interp1(f, g, ff);
[~, i0] = min(abs(ff-fN));
ia = find(si(1:i0) > -10, 1, 'last') + 1;
ib = i0 + find(si(i0:end) > -10, 1, 'first') - 2;
if si(i0) > -10, fa = NaN; fb = NaN; FBW = 0;
else, fa = ff(ia); fb = ff(ib); FBW = (fb-fa)/fN; end
b = ff >= fL & ff <= fH;
S11max = max(si(b));
Gm = 10*log10(mean(10.^(gi(b)/10)));
end
