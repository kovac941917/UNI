%% STEP 1 - Patch driven a lambda/4: progetto e ottimizzazione
% "Design and optimize the lower quarter-wavelength patch as a standalone
%  antenna, targeting a resonance frequency close to the upper edge of the
%  operating band."
clear; close all; clc;

%% Specifiche (gruppo N = 6)
c  = physconst('LightSpeed');
fN = 2.60e9;                     % Frequenza centrale [Hz]
fL = 0.85*fN;                    % Bordo inferiore: 2.21 GHz
fH = 1.15*fN;                    % Bordo superiore: 2.99 GHz
Z0 = 50;                         % Impedenza di riferimento [ohm]
lambda0 = c/fN;                  % Lunghezza d'onda a fN
dimMax  = 0.3*lambda0;           % Limite su L, W, H: 34.6 mm

fr1 = 2.95e9;                    % Risonanza obiettivo, vicina a fH [Hz]
lambda1 = c/fr1;                 % Lunghezza d'onda a fr1

%% Materiale: Rogers RO4003C
epsr1    = 3.38;
tandelta = 0.0021;

%% Dimensioni fisse
h1 = 1.524e-3;                   % Altezza [m]
W1 = 34.36e-3;                   % Larghezza [m], gia' vicina al limite

%% Stima analitica di L1 e del feed
epseff = (epsr1+1)/2 + ((epsr1-1)/2)/sqrt(1 + 12*h1/W1);
DeltaL = 0.412*h1*(epseff+0.3)*(W1/h1+0.264)/((epseff-0.258)*(W1/h1+0.8));
L1     = lambda1/(4*sqrt(epseff)) - DeltaL;      % Un solo bordo aperto

k1    = 2*pi/lambda1;
GF    = W1/(120*lambda1)*(1 - (k1*h1)^2/24);     % Conduttanza di una slot
beta1 = k1*sqrt(epseff);
d_an  = asin(sqrt(Z0*GF))/beta1;                 % Distanza feed-corto

fprintf('Formule: epseff = %.3f, DeltaL = %.2f mm, L1 = %.2f mm, feed = %.2f mm\n', ...
        epseff, DeltaL*1e3, L1*1e3, d_an*1e3);

%% Antenna di partenza
d = 3.9e-3;                      % Distanza feed-corto gia' accettata dalla mesh
lato = lambda1/15;               % Lato massimo della mesh [m]

Patch = pifa;
Patch.Length            = L1;
Patch.Width             = W1;
Patch.Height            = h1;
Patch.GroundPlaneLength = lambda0;     % Massa grande (par. 2.1)
Patch.GroundPlaneWidth  = lambda0;
Patch.ShortPinWidth     = W1;          % Corto su tutto il lato x = -L1/2
Patch.FeedOffset        = [-L1/2 + d, 0];
Patch.Substrate = dielectric('Name', 'RO4003C', 'EpsilonR', epsr1, ...
                             'LossTangent', tandelta, 'Thickness', h1);
Patch.Conductor = metal('Copper');

%% Ottimizzazione 1: L1 porta la risonanza a fr1
% Si inverte la formula di L1 usando la risonanza simulata f_ris:
%   L1 + DeltaL e' proporzionale a 1/f_ris
f_L1 = 2.70e9:0.02e9:3.10e9;
for n = 1:4
    S11 = calcolaS11(Patch, f_L1, Z0, lato);
    [S11_min, i] = min(S11);
    f_ris = f_L1(i);
    fprintf('L1 = %.2f mm: risonanza %.2f GHz, S11 = %.1f dB\n', ...
            L1*1e3, f_ris/1e9, S11_min);
    if abs(f_ris - fr1) <= 0.015e9
        break
    end
    L1 = (L1 + DeltaL)*f_ris/fr1 - DeltaL;
    Patch.Length     = L1;
    Patch.FeedOffset = [-L1/2 + d, 0];
end

%% Ottimizzazione 2: il feed regola l'adattamento
% Avvicinando il feed al corto la resistenza d'ingresso scende
d_prova = [3.9 3.5 3.2 2.9]*1e-3;
f_d     = 2.90e9:0.01e9:3.00e9;
S11_d   = nan(1, numel(d_prova));

figure; hold on; grid on;
for n = 1:numel(d_prova)
    Patch.FeedOffset = [-L1/2 + d_prova(n), 0];
    try
        S11 = calcolaS11(Patch, f_d, Z0, lato);
    catch err                    % Feed troppo vicino al corto per la mesh
        fprintf('Feed a %.1f mm non calcolabile: %s\n', d_prova(n)*1e3, err.message);
        break
    end
    S11_d(n) = min(S11);
    fprintf('Feed a %.1f mm: S11 = %.1f dB\n', d_prova(n)*1e3, S11_d(n));
    plot(f_d/1e9, S11, 'LineWidth', 1.5, ...
         'DisplayName', sprintf('feed %.1f mm', d_prova(n)*1e3));
end
xlabel('Frequenza [GHz]'); ylabel('|S_{11}| [dB]');
title('Ottimizzazione del feed'); legend('show');

[~, i] = min(S11_d);             % min ignora i NaN
d = d_prova(i);
Patch.FeedOffset = [-L1/2 + d, 0];

%% Verifica finale
f = [2.40:0.10:2.80, 2.86:0.01:3.02, 3.10:0.10:3.20]*1e9;
[S11, S] = calcolaS11(Patch, f, Z0, lato);
[S11_min, i] = min(S11);
banda = f(S11 <= -10);

fprintf('\nPatch ottimizzata: L1 = %.2f mm, W1 = %.2f mm, h1 = %.3f mm, feed = %.1f mm\n', ...
        L1*1e3, W1*1e3, h1*1e3, d*1e3);
fprintf('Limite 0.3*lambda0 = %.1f mm rispettato: %d\n', ...
        dimMax*1e3, all([L1 W1 h1] < dimMax));
fprintf('Risonanza %.2f GHz (fH = %.2f), S11 = %.1f dB\n', ...
        f(i)/1e9, fH/1e9, S11_min);
if ~isempty(banda)
    fprintf('S11 sotto -10 dB da %.2f a %.2f GHz\n', min(banda)/1e9, max(banda)/1e9);
end

figure; show(Patch);
figure;
plot(f/1e9, S11, 'b-o', 'LineWidth', 1.5); grid on;
yline(-10, 'r--', '-10 dB');
xline(fL/1e9, 'k:', 'f_L'); xline(fH/1e9, 'k:', 'f_H');
xlim([2.1 3.3]);
xlabel('Frequenza [GHz]'); ylabel('|S_{11}| [dB]');
title('Patch driven ottimizzata');
figure; smithplot(S);

%% Funzione: rifa' la mesh e calcola |S11| in dB
function [S11, S] = calcolaS11(antenna, f, Z0, lato)
    info = mesh(antenna, 'MaxEdgeLength', lato); %#ok<NASGU>
    S    = sparameters(antenna, f, Z0);
    S11  = 20*log10(abs(rfparam(S, 1, 1)));
end
