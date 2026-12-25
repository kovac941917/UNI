%% Progetto finale WET 2026-2027 - patch stacked (gruppo N = 6)
% Parte A (step 1): solo la patch inferiore, detta driven.
% Parte B (step 2): antenna completa, driven + patch superiore (parassita).
%
% Le due parti usano una driven diversa: quando si aggiunge la parassita
% la risonanza si sposta, quindi L1 e il feed vanno rifatti.
% Le formule sono quelle delle dispense, lezioni 27 e 30.

clear; close all; clc

%% ================= PARTE A - STEP 1: PATCH DRIVEN =================
%% 1) Specifiche
c  = 3e8;                      % velocita' della luce [m/s]
Z0 = 50;                       % impedenza di riferimento [ohm]
fN = 2.6e9;                    % frequenza centrale [Hz]
fL = 0.85*fN;                  % inizio banda, 2.21 GHz
fH = 1.15*fN;                  % fine banda, 2.99 GHz
lambda0 = c/fN;                % circa 115 mm
dimMax  = 0.3*lambda0;         % L, W e H devono stare sotto 34.6 mm

f1_target = 2.95e9;            % risonanza voluta per la driven, poco sotto fH

fprintf('Banda: %.2f - %.2f GHz, dimensioni sotto %.1f mm\n', fL/1e9, fH/1e9, dimMax*1e3);

%% 2) Materiale: Rogers TMM 4
epsr1     = 4.5;               % dal datasheet, a 10 GHz
tandelta1 = 0.0020;            % dal datasheet, a 10 GHz
h1        = 5e-3;              % spessore [m]

% Sopra hMAX si eccitano le onde superficiali. Qui lo supero apposta,
% perche' un substrato spesso da' piu' banda.
hMAX = 0.3*c/(2*pi*fH*sqrt(epsr1));
fprintf('h1 = %.2f mm (limite onde superficiali %.2f mm)\n', h1*1e3, hMAX*1e3);

%% 3) Larghezza
% La formula c/(2f)*sqrt(2/(epsr+1)) darebbe circa 30.7 mm.
% Prendo 32 mm, vicino ai 34 mm della parassita.
W1 = 32e-3;
assert(W1 < dimMax, 'W1 troppo grande');

%% 4) Lunghezza e feed dalle formule
lambda1 = c/f1_target;         % lunghezza d'onda nel vuoto a 2.95 GHz
k1      = 2*pi/lambda1;

% Costante dielettrica efficace e allungamento del bordo aperto
epseff1 = (epsr1+1)/2 + (epsr1-1)/2*(1+12*h1/W1)^(-1/2);
DeltaL1 = 0.412*h1*(epseff1+0.3)*(W1/h1+0.264)/((epseff1-0.258)*(W1/h1+0.8));

% Patch lambda/4: un lato in corto, uno solo aperto
L1 = lambda1/(4*sqrt(epseff1)) - DeltaL1;

% Resistenza al bordo aperto (una sola slot che irradia)
GF  = W1/(120*lambda1)*(1-(k1*h1)^2/24);
Rr1 = 1/GF;

% Distanza del feed dal corto per avere 50 ohm.
% Sotto i 4 mm la mesh di pifa da' errore.
beta1 = k1*sqrt(epseff1);
d1    = max(asin(sqrt(Z0/Rr1))/beta1, 4e-3);

fprintf('\n--- Formule (f = %.2f GHz) ---\n', f1_target/1e9);
fprintf('eps_eff = %.3f, DeltaL = %.2f mm\n', epseff1, DeltaL1*1e3);
fprintf('L1 = %.2f mm, W1 = %.2f mm\n', L1*1e3, W1*1e3);
fprintf('R al bordo = %.0f ohm, feed a %.2f mm dal corto\n', Rr1, d1*1e3);

%% 5) Antenna
Lmassa = 55e-3;                % lato della massa. Per la verifica finale: lambda0
lato   = lambda0/28;           % lato massimo della mesh, circa 4.1 mm
                               % (con la mesh automatica la risonanza esce sbagliata)

Patch = pifa;
Patch.Length            = L1;
Patch.Width             = W1;
Patch.Height            = h1;
Patch.GroundPlaneLength = Lmassa;
Patch.GroundPlaneWidth  = Lmassa;
Patch.ShortPinWidth     = W1;          % corto su tutto il lato x = -L/2
Patch.FeedOffset        = [-L1/2 + d1, 0];
Patch.Substrate = dielectric('Name', 'TMM4', 'EpsilonR', epsr1, ...
                             'LossTangent', tandelta1, 'Thickness', h1);
Patch.Conductor = metal('Copper');

figure; show(Patch);
figure; mesh(Patch, 'MaxEdgeLength', lato);

%% 6) Prima simulazione, con la L1 delle formule
% Prima una scansione larga (50 MHz), poi una fine (10 MHz) vicino al minimo
f_larga   = (2.4:0.05:3.4)*1e9;
S11_larga = 20*log10(abs(rfparam(sparameters(Patch, f_larga, Z0), 1, 1)));
[~, i]    = min(S11_larga);

f_fine   = f_larga(i) + (-40:10:40)*1e6;
S11_fine = 20*log10(abs(rfparam(sparameters(Patch, f_fine, Z0), 1, 1)));
[S11_ris, i] = min(S11_fine);
f_ris        = f_fine(i);

fprintf('\nRisonanza a %.3f GHz (target %.3f GHz), S11 = %.1f dB\n', ...
        f_ris/1e9, f1_target/1e9, S11_ris);

figure; plot(f_larga/1e9, S11_larga, 'o-'); hold on
plot(f_fine/1e9, S11_fine, 'LineWidth', 1.5);
xline([fL fH]/1e9, '--k'); xline(f1_target/1e9, ':b'); yline(-10, ':r');
hold off; grid on
xlabel('Frequenza [GHz]'); ylabel('|S_{11}| [dB]');
title('Patch driven con le misure delle formule')

%% 7) Correggo L1 per portare la risonanza a 2.95 GHz
% La risonanza va come 1/(L1 + DeltaL1): se e' troppo bassa accorcio la patch.
% Dal secondo giro uso la retta che passa per le ultime due prove (secante).
f_scan = f1_target + (-300:50:300)*1e6;

L_prove   = L1;                % tengo tutte le prove, alla fine scelgo la migliore
f_prove   = f_ris;
S11_prove = S11_ris;
L_nuova   = (L1 + DeltaL1)*f_ris/f1_target - DeltaL1;

for giro = 1:4
    if abs(f_prove(end) - f1_target) <= 12e6      % il passo fine e' 10 MHz
        break
    end

    Patch.Length     = L_nuova;
    Patch.FeedOffset = [-L_nuova/2 + d1, 0];
    [f_ris, S11_ris] = trovaRisonanza(Patch, f_scan, Z0, lato);
    fprintf('  prova %d: L1 = %.2f mm, risonanza %.3f GHz, S11 = %.1f dB\n', ...
            giro, L_nuova*1e3, f_ris/1e9, S11_ris);

    L_prove(end+1)   = L_nuova;  %#ok<SAGROW>
    f_prove(end+1)   = f_ris;    %#ok<SAGROW>
    S11_prove(end+1) = S11_ris;  %#ok<SAGROW>

    df = f_prove(end) - f_prove(end-1);
    if df == 0
        break
    end
    L_nuova = L_prove(end) + (f1_target - f_prove(end))*(L_prove(end) - L_prove(end-1))/df;
end

[~, i] = min(abs(f_prove - f1_target));
L1opt  = L_prove(i);
fprintf('L1 ottimizzata = %.2f mm (dalle formule %.2f mm), risonanza %.3f GHz, S11 = %.1f dB\n', ...
        L1opt*1e3, L1*1e3, f_prove(i)/1e9, S11_prove(i));

%% 8) Sposto il feed per adattare a 50 ohm
% Piu' il feed e' lontano dal corto, piu' la resistenza sale.
% Provo 6 posizioni e tengo quella con S11 piu' basso.
d_prove = linspace(4e-3, min(L1opt-2.5e-3, 2.2*d1), 6);
f_feed  = linspace(2.75e9, 3.45e9, 21);     % verso l'alto: il feed induttivo sposta li' il minimo
S11_d   = zeros(size(d_prove));
f_d     = zeros(size(d_prove));

Patch.Length = L1opt;
for n = 1:numel(d_prove)
    Patch.FeedOffset = [-L1opt/2 + d_prove(n), 0];
    info = mesh(Patch, 'MaxEdgeLength', lato);
    S11  = 20*log10(abs(rfparam(sparameters(Patch, f_feed, Z0), 1, 1)));
    [S11_d(n), i] = min(S11);
    f_d(n) = f_feed(i);
    fprintf('  feed a %.2f mm: S11 = %.1f dB a %.3f GHz\n', d_prove(n)*1e3, S11_d(n), f_d(n)/1e9);
end
[~, i] = min(S11_d);
d1opt  = d_prove(i);

figure; yyaxis left; plot(d_prove*1e3, S11_d, '-o'); ylabel('|S_{11}| minimo [dB]')
yyaxis right; plot(d_prove*1e3, f_d/1e9, '-s'); ylabel('Frequenza del minimo [GHz]')
xlabel('Distanza del feed dal corto [mm]'); grid on
title('Scelta della posizione del feed')

% Il feed nuovo sposta un po' la risonanza: ultimo ritocco a L1
Patch.FeedOffset = [-L1opt/2 + d1opt, 0];
f_ris = trovaRisonanza(Patch, f_feed, Z0, lato);
L1opt = (L1opt + DeltaL1)*f_ris/f1_target - DeltaL1;

Patch.Length     = L1opt;
Patch.FeedOffset = [-L1opt/2 + d1opt, 0];
info = mesh(Patch, 'MaxEdgeLength', lato);

%% 9) Risultati della driven
% Passo di 10 MHz vicino alla risonanza, piu' largo lontano
f_A = [linspace(2.6e9, f1_target-0.15e9, 5), ...
       linspace(f1_target-0.14e9, f1_target+0.15e9, 30), ...
       linspace(f1_target+0.2e9, 3.3e9, 4)];
S_A     = sparameters(Patch, f_A, Z0);
gamma_A = rfparam(S_A, 1, 1);
S11_A   = 20*log10(abs(gamma_A));
Zin_A   = Z0*(1+gamma_A)./(1-gamma_A);

[S11min_A, i] = min(S11_A);
f1opt  = f_A(i);
Zris_A = Zin_A(i);

% Banda sotto -10 dB
sotto = f_A(S11_A <= -10);
if isempty(sotto)
    fa_A = NaN;  fb_A = NaN;  FBW_A = 0;
else
    fa_A  = min(sotto);
    fb_A  = max(sotto);
    FBW_A = (fb_A - fa_A)/f1opt;
end

fprintf('\n=== STEP 1 - patch driven finale ===\n');
fprintf('L1 = %.2f mm, W1 = %.2f mm, h1 = %.2f mm, feed a %.2f mm dal corto\n', ...
        L1opt*1e3, W1*1e3, h1*1e3, d1opt*1e3);
fprintf('Risonanza %.3f GHz, S11 = %.1f dB, Zin = %.1f %+.1fj ohm\n', ...
        f1opt/1e9, S11min_A, real(Zris_A), imag(Zris_A));
fprintf('Banda a -10 dB: %.3f - %.3f GHz (%.2f %%)\n', fa_A/1e9, fb_A/1e9, 100*FBW_A);
fprintf('L1, W1, h1 rispetto a lambda0: %.3f, %.3f, %.3f (massimo 0.3)\n', ...
        L1opt/lambda0, W1/lambda0, h1/lambda0);

figure; plot(f_A/1e9, S11_A, 'LineWidth', 1.5); hold on
xline([fL fH]/1e9, '--k', {'f_L','f_H'}); yline(-10, ':r'); hold off; grid on
xlabel('Frequenza [GHz]'); ylabel('|S_{11}| [dB]'); title('Step 1 - |S_{11}| della driven')

figure; plot(f_A/1e9, real(Zin_A), f_A/1e9, imag(Zin_A), 'LineWidth', 1.5); grid on
legend('R_{in}', 'X_{in}'); xlabel('Frequenza [GHz]'); ylabel('Z_{in} [\Omega]')
title('Step 1 - impedenza d''ingresso')

figure; smithplot(S_A); title('Step 1 - carta di Smith')

%% 10) Guadagno realizzato della driven, verso l'alto
G_A = pattern(Patch, f1opt, 0, 90, 'Type', 'realizedgain');
fprintf('Guadagno realizzato a %.3f GHz: %.2f dBi\n', f1opt/1e9, G_A);

%% ================= PARTE B - STEP 2: PATCH STACKED =================
%% 11) Materiale della parassita: ROHACELL 71 HF
epsr2     = 1.07;
h2        = 7.4e-3;            % [m], da confermare a catalogo
Htot      = h1 + h2;           % altezza totale

%% 12) Parassita: stima con le formule
% Sotto ci sono due strati (TMM 4 e schiuma): calcolo una eps_r equivalente
% e riuso le formule della driven. L'accoppiamento tra le patch qui non c'e'.
f2_target = 2.30e9;                            % vicino al bordo basso della banda
W2 = 34e-3;
epsrEq  = Htot/(h1/epsr1 + h2/epsr2);
epseff2 = (epsrEq+1)/2 + (epsrEq-1)/2*(1+12*Htot/W2)^(-1/2);
DeltaL2 = 0.412*Htot*(epseff2+0.3)*(W2/Htot+0.264)/((epseff2-0.258)*(W2/Htot+0.8));
L2an = c/(4*f2_target*sqrt(epseff2)) - DeltaL2;
fprintf('\n--- Parassita, stima analitica (f2 = %.2f GHz) ---\n', f2_target/1e9);
fprintf('eps_r equivalente = %.3f, eps_eff = %.3f, DeltaL = %.2f mm, L2 = %.2f mm\n', ...
    epsrEq, epseff2, DeltaL2*1e3, L2an*1e3);

%% 13) Misure dell'antenna completa
% Trovate ottimizzando insieme L1, L2, h2, feed e massa (FDTD, poi MATLAB).
% Le due patch sono larghe uguali (W2) perche' hanno il corto in comune.
L1s = 15.1e-3;                 % driven
L2s = 18.3e-3;                 % parassita
ds  = 12.0e-3;                 % distanza del feed dal corto
Lgs = 50.3e-3;  Wgs = 36e-3;   % massa
wf  = 2e-3;                    % striscia del feed, come un pin da circa 1 mm

assert(max([L1s L2s W2 Htot]) < dimMax, 'Una dimensione supera 0.3*lambda0');
assert(ds < L1s, 'Il feed deve stare sotto la patch driven');

fprintf('\n             sola driven   antenna completa\n');
fprintf('L1   [mm]      %6.2f        %6.2f\n', L1opt*1e3, L1s*1e3);
fprintf('W    [mm]      %6.2f        %6.2f\n', W1*1e3, W2*1e3);
fprintf('feed [mm]      %6.2f        %6.2f\n', d1opt*1e3, ds*1e3);
fprintf('L2   [mm]         -          %6.2f  (formula %.2f)\n', L2s*1e3, L2an*1e3);

%% 14) Modello 3D dell'antenna completa
% Uso customAntenna perche' pifa e pcbStack mettono il dielettrico su tutta la massa.
% Al posto della schiuma c'e' aria: con la schiuma MATLAB dava |S11| > 0 dB.
% Nel FDTD questo cambio sposta |S11| massimo di circa 0.1 dB.
% Attenzione: il TMM4 del catalogo MATLAB ha eps_r = 4.7, non 4.5.
%
% Con alcune mesh MATLAB ignora il dielettrico senza avvisare. Lo controllo
% con Rin a 100 MHz: circa 5.7-6.0 uohm se lo vede, 0.8 uohm se non lo vede.
% Se il controllo fallisce provo la mesh successiva.
Rmin = 5.6e-6;                 % soglia valida solo per queste misure
for lato_B = [2.3 2.4 2.5 2.7 3.0]*1e-3
    antS = makeStacked(L1s,L2s,W2,h1,h2,ds,Lgs,Wgs,wf,lato_B);
    Rlf = real(impedance(antS, 0.1e9));
    fprintf('mesh %.1f mm: Rin(100 MHz) = %.2f uohm\n', lato_B*1e3, Rlf*1e6);
    if Rlf > Rmin, break; end
end
assert(Rlf > Rmin, 'Nessuna mesh va bene: il dielettrico viene ignorato');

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

%% 16) Confronto con il simulatore FDTD (stesse misure, con la schiuma)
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
[FBWr, fa_r, fb_r, S11max_r, Gmedio_r] = specifiche(fref, s11_47, Gr_47, fL, fH, fN);
Fmerito = (FBWs/0.30)*(10^(Gmedio/10)/1.995);
esito = {'NO','SI'};

fprintf('\n=== STEP 2 - stacked folded patch ===\n');
fprintf('                          MATLAB     FDTD 4.7   richiesto\n');
fprintf('|S11| max in banda [dB]   %6.2f     %6.2f     <= -10   %s\n', S11max, S11max_r, esito{1+(S11max<=-10)});
fprintf('Guadagno medio [dBi]      %6.2f     %6.2f     >= 3     %s\n', Gmedio, Gmedio_r, esito{1+(Gmedio>=3)});
fprintf('FBW a -10 dB [%%]          %6.1f     %6.1f     >= 30    %s\n', 100*FBWs, 100*FBWr, esito{1+(FBWs>=0.30)});
fprintf('Banda a -10 dB [GHz]    %.3f-%.3f  %.3f-%.3f\n', fas/1e9, fbs/1e9, fa_r/1e9, fb_r/1e9);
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
Step1 = struct('f1',f1opt,'L1',L1opt,'W1',W1,'h1',h1,'d1',d1opt,'epsr1',epsr1, ...
    'tandelta1',tandelta1,'FBW',FBW_A,'S11min',S11min_A,'Zin',Zris_A);
Step2 = struct('L1',L1s,'L2',L2s,'W',W2,'h1',h1,'h2',h2,'d',ds,'Lg',Lgs,'Wg',Wgs, ...
    'f',fst,'S11dB',s11sdB,'Gr',Grs,'S11max',S11max,'Gmedio',Gmedio,'FBW',FBWs);
save('Step1_Step2_StackedPatch.mat','Step1','Step2');
disp('Risultati salvati in Step1_Step2_StackedPatch.mat')

%% ================= FUNZIONI (lasciarle in fondo al file) =================
function [f_ris, S11_ris] = trovaRisonanza(ant, f, Z0, lato)
% Rifa' la mesh e cerca il minimo di |S11|: scansione larga, poi passo di 10 MHz.
info = mesh(ant, 'MaxEdgeLength', lato); %#ok<NASGU>
S11  = abs(rfparam(sparameters(ant, f, Z0), 1, 1));
[~, i] = min(S11);

passo  = f(2) - f(1);
f_fine = linspace(f(i)-passo, f(i)+passo, 2*round(passo/10e6)+1);
S11    = abs(rfparam(sparameters(ant, f_fine, Z0), 1, 1));
[S11_ris, i] = min(S11);
S11_ris = 20*log10(S11_ris);
f_ris   = f_fine(i);
end

function ant = makeStacked(L1, L2, W, h1, h2, d, Lg, Wg, wf, edge)
% Le due patch hanno il corto in x = 0 e il bordo aperto in x = L1 e x = L2.
H = h1 + h2;
m = piano(Lg,Wg,L2/2,0) + piano(L1,W,L1/2,h1);          % massa + driven
m = m + piano(L2,W,L2/2,H);                             % parassita
m = m + parete(h1,W,0,h1/2);                            % corto, tratto inferiore
m = m + parete(h2,W,0,h1+h2/2);                         % corto, tratto superiore
aria = shape.Box('Length',Lg,'Width',Wg,'Height',H,'Dielectric','Air');   % aria tutto intorno
[~] = translate(aria,[L2/2 0 H/2]);
tmm4 = shape.Box('Length',L1,'Width',W,'Height',h1,'Dielectric','TMM4');
[~] = translate(tmm4,[L1/2 0 h1/2]);
ant = customAntenna('Shape', addSubstrate(m, add(aria,tmm4)));
[~] = createFeed(ant, [d 0 0], 1, 'FeedShape', parete(h1,wf,d,h1/2));
[~] = mesh(ant,'MaxEdgeLength',edge);
end

function r = piano(L, W, x, z)
% Piastra orizzontale con centro in (x,0,z)
r = shape.Rectangle('Length',L,'Width',W);
[~] = translate(r,[x 0 z]);
end

function r = parete(h, W, x, z)
% Piastra verticale con centro in (x,0,z)
r = shape.Rectangle('Length',h,'Width',W);
[~] = rotateY(r,90);
[~] = translate(r,[x 0 z]);
end

function [FBW, fa, fb, S11max, Gm] = specifiche(f, s, g, fL, fH, fN)
% Banda a -10 dB attorno a fN, |S11| massimo e guadagno medio in banda
% (la media del guadagno e' fatta in lineare, non in dB)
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
