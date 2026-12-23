%% ANTENNA COMPLETA: patch driven + patch stacked con parete di corto comune
% Progetto WET 2026-2027 - gruppo N = 6, banda 2.21 - 2.99 GHz
% Parte da prova_patch_pifa.m. L'oggetto pifa ha una sola patch, quindi qui si
% usa pcbStack (come nella sezione "stacked" di Lezione4_Patch.m).
% Formule: Step1_DrivenPatch (solo patch inferiore) e dispense WET, lezioni 25-28 e 30.
% Obiettivo: S11 con due minimi e sotto -10 dB in tutta la banda (Figura 3).
clear; clc; close all;

%% 1. Specifiche di progetto
N  = 6;
fN = (2000 + 100*N) * 1e6;      % Frequenza centrale [Hz] (2.6 GHz)
fL = 0.85 * fN;                 % Bordo inferiore banda (2.21 GHz)
fH = 1.15 * fN;                 % Bordo superiore banda (2.99 GHz)

c = 3e8;
lambda0 = c / fN;               % Lunghezza d'onda a fN [m] (115.4 mm)
Z0 = 50;                        % Impedenza di riferimento [Ohm]
max_dim = 0.3 * lambda0;        % Limite su L, W, H (34.6 mm)

%% 2. Parametri della Table 1 (sono gli unici valori da modificare)
% --- Patch inferiore (driven) ---
L1 = 15e-3;                     % Lunghezza, dal centro dei via al bordo aperto [m]
W1 = 32e-3;                     % Larghezza [m]

% --- Patch superiore (stacked) ---
L2 = 16.5e-3;                   % Lunghezza, dal centro dei via al bordo aperto [m]
W2 = 28e-3;                     % Larghezza [m]

% --- Altezze ---
h1 = 3.048e-3;                  % Massa -> driven: 2 fogli RO4350B da 1.524 mm [m]
                                % (supera hMAX: alternativa 2.286e-3 = 1.524 + 0.762 mm)
h2 = 8e-3;                      % Driven -> stacked: schiuma [m]

% --- Dielettrici ---
er1   = 3.48;                   % Rogers RO4350B (valore "process" di catalogo)
tand1 = 0.0031;                 % Rogers RO4350B a 2.5 GHz
er2   = 1.07;                   % ROHACELL 71 HF a 2.5 GHz
tand2 = 0.0002;                 % ROHACELL 71 HF a 2.5 GHz (limite massimo)

% --- Feed sulla driven ---
xf = 11e-3;                     % Distanza dal centro dei via [m]
yf = 0;                         % Sull'asse di simmetria [m]

%% 3. Formule analitiche (stima iniziale)
% Le formule danno il punto di partenza. I valori della sezione 2 vengono
% dall'ottimizzazione, quindi non coincidono: qui sotto si vede di quanto.
f1    = 2.95e9;                 % Risonanza obiettivo della driven (Step 1) [Hz]
eps0  = 8.854e-12;              % Permittivita' del vuoto [F/m]
mu0   = 4*pi*1e-7;              % Permeabilita' del vuoto [H/m]
sigma = 5.8e7;                  % Conducibilita' del rame [S/m]

% --- Banda richiesta -> fattore di qualita' massimo (dispense 86.5.2) ---
B     = (fH - fL) / fN;                      % Banda relativa richiesta (0.30)
Gmax  = 10^(-10/20);                         % |Gamma| a -10 dB
S     = (1 + Gmax) / (1 - Gmax);             % VSWR corrispondente (1.925)
QTmax = (S - 1) / (B*sqrt(S));               % QT massimo ammesso (2.22)

% --- Limiti sullo spessore del substrato ---
hMAX  = 0.3*c / (2*pi*fH*sqrt(er1));         % Onde superficiali (Step 1)
hRIS  = 0.11 * lambda0;                      % Oltre non c'e' risonanza (dispense 86.7)

% --- Patch inferiore (driven): formule dello Step 1 ---
W1_f  = c/(2*f1) * sqrt(2/(er1 + 1));        % Larghezza da formula
ee1   = (er1+1)/2 + (er1-1)/2 / sqrt(1 + 12*h1/W1);     % Permittivita' efficace
dL1   = 0.412*h1 * (ee1+0.3)*(W1/h1+0.264) / ((ee1-0.258)*(W1/h1+0.8));
L1_f  = c/(4*f1*sqrt(ee1)) - dL1;            % lambda/4: un solo bordo aperto
f1_L1 = c/(4*sqrt(ee1)*(L1 + dL1));          % Risonanza prevista con la L1 scelta

lambda1 = c/f1;
k1    = 2*pi/lambda1;
GF    = W1/(120*lambda1) * (1 - (k1*h1)^2/24);          % Conduttanza della slot
Rb    = 1/GF;                                % Resistenza al bordo: una sola slot
beta1 = k1*sqrt(ee1);
xf_f  = asin(sqrt(Z0/Rb)) / beta1;           % Feed dal corto: Rin = Rb*sin^2(beta*d)

% --- Fattori di qualita' della sola driven (dispense 86.5.1) ---
QR    = 2*(2*pi*f1)*eps0*er1/(h1*GF/W1) * L1_f/4;       % Radiazione
QD    = 1/tand1;                             % Dielettrico
QC    = h1*sqrt(pi*f1*mu0*sigma);            % Conduttore
QT    = 1/(1/QR + 1/QD + 1/QC);              % Onde superficiali trascurate
B1    = (S - 1) / (QT*sqrt(S));              % Banda della sola driven

% --- Direttivita' della sola driven (dispense 86.2 e 90.6.1) ---
D1dB  = 10*log10(8*W1/lambda0) - 3;          % Una sola slot: 3 dB in meno

% --- Patch superiore (stacked) ---
% Le dispense (88.3) dicono solo che vede la somma dei due spessori e una
% combinazione delle due permittivita'. Qui la combinazione e' quella di due
% condensatori in serie: e' un'aggiunta, non una formula delle dispense.
hT    = h1 + h2;
er12  = hT / (h1/er1 + h2/er2);
ee2   = (er12+1)/2 + (er12-1)/2 / sqrt(1 + 12*hT/W2);
dL2   = 0.412*hT * (ee2+0.3)*(W2/hT+0.264) / ((ee2-0.258)*(W2/hT+0.8));
f2_L2 = c/(4*sqrt(ee2)*(L2 + dL2));          % Risonanza prevista con la L2 scelta

fprintf('--- Formule analitiche ---\n');
fprintf('QT massimo per il %.0f%% di banda: %.2f\n', 100*B, QTmax);
fprintf('Sola driven: QT = %.1f, banda = %.1f%% -> serve la patch stacked\n', QT, 100*B1);
fprintf('W1:  formula %.1f mm, scelta %.1f mm\n', W1_f*1e3, W1*1e3);
fprintf('L1:  formula %.1f mm, scelta %.1f mm (eps_eff %.2f, DeltaL %.2f mm)\n', ...
        L1_f*1e3, L1*1e3, ee1, dL1*1e3);
fprintf('xf:  formula %.1f mm, scelta %.1f mm (R al bordo %.0f ohm)\n', ...
        xf_f*1e3, xf*1e3, Rb);
fprintf('Risonanze previste prese da sole: driven %.2f GHz, stacked %.2f GHz\n', ...
        f1_L1/1e9, f2_L2/1e9);
fprintf('Direttivita'' stimata della sola driven: %.1f dBi\n', D1dB);
if h1 > hMAX
    warning('h1 = %.2f mm supera il limite per le onde superficiali (%.2f mm).', ...
            h1*1e3, hMAX*1e3);
end
if hT > hRIS
    warning('h1+h2 = %.1f mm supera 0.11*lambda0 (%.1f mm).', hT*1e3, hRIS*1e3);
end
fprintf('\n');

%% 4. Dati costruttivi
Lb = 34e-3;                     % Lato della scheda: massa e dielettrici [m]
d_feed = 1.27e-3;               % Diametro del pin del connettore SMA [m]
d_via  = 1.2e-3;                % Diametro dei via che formano la parete di corto [m]
y_via  = (-12:4:12)' * 1e-3;    % 7 via, uno ogni 4 mm [m]
bordo  = 1.5e-3;                % Metallo oltre il centro dei via [m]
x_via  = -Lb/2 + 2e-3;          % I via sono a 2 mm dal bordo della scheda [m]

% Controllo del vincolo L, W, H < 0.3*lambda0 (dielettrici compresi)
H = h1 + h2;
fprintf('Banda: %.2f - %.2f GHz\n', fL/1e9, fH/1e9);
fprintf('Scheda %.1f x %.1f mm, altezza %.1f mm (limite %.1f mm)\n', ...
        Lb*1e3, Lb*1e3, H*1e3, max_dim*1e3);
if max([Lb, H]) >= max_dim
    warning('Le dimensioni superano il limite 0.3*lambda0.');
end

%% 5. Creazione dell'antenna
sub1 = dielectric('Name', 'RO4350B', 'EpsilonR', er1, ...
                  'LossTangent', tand1, 'Thickness', h1);
sub2 = dielectric('Name', 'ROHACELL71HF', 'EpsilonR', er2, ...
                  'LossTangent', tand2, 'Thickness', h2);

% Le due patch partono dallo stesso bordo (i via) e finiscono a L1 e L2
driven  = antenna.Rectangle('Length', L1 + bordo, 'Width', W1, ...
                            'Center', [x_via + (L1 - bordo)/2, 0]);
stacked = antenna.Rectangle('Length', L2 + bordo, 'Width', W2, ...
                            'Center', [x_via + (L2 - bordo)/2, 0]);
massa   = antenna.Rectangle('Length', Lb, 'Width', Lb);

ant = pcbStack;
ant.Name           = 'Stacked folded patch 2.6 GHz';
ant.BoardShape     = massa;
ant.BoardThickness = h1 + h2;
% Strati dall'alto: 1 = stacked, 2 = schiuma, 3 = driven, 4 = RO4350B, 5 = massa
ant.Layers         = {stacked, sub2, driven, sub1, massa};
ant.FeedLocations  = [x_via + xf, yf, 3, 5];    % dalla driven alla massa
ant.FeedDiameter   = d_feed;

% Parete di corto comune: via dalla stacked alla driven e dalla driven alla massa
uno = ones(size(y_via));
ant.ViaLocations   = [x_via*uno, y_via, 1*uno, 3*uno;
                      x_via*uno, y_via, 3*uno, 5*uno];
ant.ViaDiameter    = d_via * ones(1, 2*numel(y_via));
ant.Conductor      = metal('Copper');

figure('Name', 'Geometria');
show(ant);
title('Patch driven + stacked con parete di corto comune');

%% 6. Convergenza della mesh (suggerimento 5 della traccia)
% I dielettrici sono spessi (3 e 8 mm): con triangoli da 5 mm c'e' circa uno
% strato solo di tetraedri e il risultato puo' essere impreciso. Si ripete il
% calcolo con mesh piu' fini: il risultato e' affidabile quando due curve
% successive quasi coincidono.
lati_mesh = [5e-3, 4e-3, 3e-3]; % Lato massimo della mesh [m], dal piu' largo

% 13 punti in banda (fL e fH compresi) e 4 fuori banda
freq = [2.0e9, 2.1e9, linspace(fL, fH, 13), 3.1e9, 3.2e9];

S11_mesh = nan(numel(freq), numel(lati_mesh));
fig_mesh = figure('Name', 'Convergenza della mesh');
hold on; grid on;
yline(-10, 'r--', 'HandleVisibility', 'off');
xline(0.85, 'k:', 'HandleVisibility', 'off');
xline(1.15, 'k:', 'HandleVisibility', 'off');
xlabel('Frequenza normalizzata f/f_N');
ylabel('|S_{11}| [dB]');
title('S_{11} al variare della mesh');

for m = 1:numel(lati_mesh)
    figure('Name', sprintf('Mesh %.0f mm', lati_mesh(m)*1e3));
    mesh(ant, 'MaxEdgeLength', lati_mesh(m));
    drawnow;

    inizio = tic;
    s      = sparameters(ant, freq, Z0);
    S11    = squeeze(rfparam(s, 1, 1));
    S11_mesh(:, m) = 20 * log10(abs(S11));
    fprintf('Mesh %.0f mm: calcolata in %.1f minuti\n', ...
            lati_mesh(m)*1e3, toc(inizio)/60);

    % Il grafico e i dati si salvano dopo ogni mesh: se la successiva e'
    % troppo lenta o finisce la memoria, i risultati precedenti restano
    figure(fig_mesh);
    plot(freq/fN, S11_mesh(:, m), '-o', 'LineWidth', 1.5, ...
         'DisplayName', sprintf('mesh %.0f mm', lati_mesh(m)*1e3));
    legend('Location', 'best');
    drawnow;
    saveas(fig_mesh, 'convergenza_mesh.png');
    save('convergenza_mesh.mat', 'freq', 'lati_mesh', 'S11_mesh');
end

%% 7. Risultato con la mesh piu' fine
S11_dB = S11_mesh(:, end);
Zin    = Z0 * (1 + S11) ./ (1 - S11);   % ricavata da S11: nessun altro calcolo

in_banda = freq >= fL - 1 & freq <= fH + 1;
peggiore = max(S11_dB(in_banda));
fprintf('\nS11 peggiore in banda: %.1f dB\n', peggiore);
if peggiore <= -10
    fprintf('Specifica sulla banda rispettata nei punti calcolati.\n');
else
    fprintf('Specifica sulla banda NON rispettata: i parametri vanno ritoccati.\n');
end

%% 8. Grafici: S11, impedenza e carta di Smith
fig = figure('Name', 'Risultati', 'Position', [100 100 1100 350]);

subplot(1,3,1);
plot(freq/fN, S11_dB, 'b-o', 'LineWidth', 1.5); hold on;
yline(-10, 'r--', '-10 dB');
xline(0.85, 'k:'); xline(1.15, 'k:');
grid on; ylim([-35 0]);
xlabel('Frequenza normalizzata f/f_N');
ylabel('|S_{11}| [dB]');
title('Coefficiente di riflessione');

subplot(1,3,2);
plot(freq/1e9, real(Zin), 'b', 'LineWidth', 1.5); hold on;
plot(freq/1e9, imag(Zin), 'r', 'LineWidth', 1.5);
yline(50, 'b:'); yline(0, 'k:');
grid on;
xlabel('Frequenza [GHz]');
ylabel('Impedenza [\Omega]');
legend('Re(Z_{in})', 'Im(Z_{in})', 'Location', 'best');
title('Impedenza di ingresso');

subplot(1,3,3);
smithplot(s);
title('Carta di Smith (50 \Omega)');

saveas(fig, 'risultati_stacked.png');

%% 9. Guadagno realizzato broadside (facoltativo: aggiunge 5 frequenze)
calcola_guadagno = false;       % metti true quando S11 va bene
if calcola_guadagno
    fg = linspace(fL, fH, 5);
    Gr = zeros(size(fg));
    for k = 1:numel(fg)
        % Con materiali con perdite pattern() restituisce il guadagno [dBi]
        G     = pattern(ant, fg(k), 0, 90);
        gamma = interp1(freq, S11.', fg(k));
        Gr(k) = G + 10*log10(1 - abs(gamma)^2);
        fprintf('%.2f GHz: guadagno realizzato %.1f dBi\n', fg(k)/1e9, Gr(k));
    end
    fprintf('Media in banda: %.1f dBi (specifica: almeno 3 dBi)\n', ...
            10*log10(mean(10.^(Gr/10))));
end
