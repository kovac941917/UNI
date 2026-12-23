clc
close all

%% Specifiche
c = 3e8;                    % velocita' della luce [m/s], come nel documento
fN = 2.6e9;                 % frequenza centrale di progetto [Hz]
fL = 0.85*fN;               % 2.21 GHz
fH = 1.15*fN;               % 2.99 GHz
f0 = 2.95e9;                % risonanza della driven, vicina al bordo alto fH [Hz]
f = 2.4e9:0.025e9:3.4e9;    % banda di analisi [Hz]
lambda0 = c/fN;             % ~115.4 mm (riferimento per i vincoli e la massa)
lambda1 = c/f0;             % lunghezza d'onda alla risonanza della driven
Rin = 50;                   % impedenza d'ingresso desiderata = Z0 [ohm]
dimMAX = 0.3*lambda0;       % limite per L, W, H (massa esclusa): 34.62 mm

%% Proprieta' del dielettrico: Trans-Tech D-450
epsr = 4.5;
tandelta = 0.0004;
h = 1.524e-3;               % spessore [m]

% Spessore massimo per non eccitare il modo TM0, al bordo alto della banda
hMAX = 0.3*c/(2*pi*fH*sqrt(epsr));      % ~2.26 mm

if h > hMAX
    disp('Substrate thickness too high!')
end

% Larghezza ( alla frequenza f0)
W = c/(2*f0)*sqrt(2/(epsr+1));          % ~30.66 mm

% Permittivita' efficace
epseff = (epsr+1)/2 + ((epsr-1)/2)/(sqrt(1+12*h/W));   % ~4.135

% Allungamento di frangia (Hammerstad), su UN SOLO bordo aperto
DeltaL = h*0.412*(epseff+0.3)*(W/h+0.264)/((epseff-0.258)*(W/h+0.8));   % ~0.70 mm

% Lunghezza: lambda/4 -> L + DeltaL = lambda_g/4
Leff = c/(4*f0*sqrt(epseff));
L = Leff - DeltaL;                      % ~11.80 mm

% Vincolo dimensionale, verificato sulla struttura radiante (patch, corto e
% dielettrico sotto la patch): in pifa il substrato e' grande quanto la massa
if max([L W h]) >= dimMAX
    disp('Patch dimensions too large!')
end

% Numero d'onda (alla frequenza della driven)
k0 = 2*pi/lambda1;

% Resistenza al bordo aperto: per la lambda/4 c'e' una sola slot radiante,
% quindi Rr = 1/G_F, il doppio di quella della patch lambda/2 del PDF
% (forma del PDF: Rr = 60*lambda0/W*(...)^(-1); con una slot il fattore diventa 120)
Rr = 120*lambda1/W*(1-1/24*(k0*h)^2)^(-1);   % ~398 ohm

% Posizione dell'alimentazione misurata DAL CORTO: Rin(d) = Rr*sin^2(beta*d)
% (nel PDF Rin = Rr*cos^2(beta*Lfeed) dal centro; beta con sqrt(epseff) come nelle dispense)
beta = k0*sqrt(epseff);
l1 = 1/beta*asin(sqrt(Rin/Rr));         % ~2.88 mm dal corto

fprintf('W = %.2f mm, L = %.2f mm, eps_eff = %.3f, DeltaL = %.3f mm\n', W*1e3, L*1e3, epseff, DeltaL*1e3);
fprintf('Rr = %.0f ohm, feed a %.2f mm dal corto, hMAX = %.2f mm\n', Rr, l1*1e3, hMAX*1e3);

%% Progetto della patch 
Patch = pifa();

Patch.Length = L;
Patch.Width = W;
Patch.Height = h;                       % solo D-450 (nel PDF era 2*h)
Patch.ShortPinWidth = W;                % parete di corto su tutto il lato x = -L/2
Patch.FeedOffset = [-L/2 + l1, 0];      % feed a l1 dal corto, sull'asse della patch
Patch.GroundPlaneLength = lambda0;      % massa grande (nel PDF 2*L): limita gli effetti di bordo
Patch.GroundPlaneWidth = lambda0;

show(Patch)

%% Assegno i materiali alla patch (PDF p.1)
Patch.Conductor = metal("Name",'Copper');
D450 = dielectric('Name','TransTechD450','EpsilonR',epsr,'LossTangent',tandelta);
Patch.Substrate = D450;

show(Patch);
%% Controllo la mesh
% pifa non genera la mesh se il feed e' troppo vicino al corto ("Short pin and
% feed pin are too close"): si parte dal valore analitico l1 e si sposta il feed
% di 0.25 mm alla volta fino alla prima posizione con mesh valida.
meshEdge = lambda0/15;                  % lato massimo della mesh
L_ana = L;
l1_ana = l1;
while ~aggiornaPatch(Patch,L,l1,meshEdge)
    l1 = l1 + 0.25e-3;
    if l1 > L - 1e-3
        error('Nessuna posizione del feed valida lungo la patch')
    end
end
fprintf('Feed: analitico %.2f mm, usato %.2f mm dal corto\n', l1_ana*1e3, l1*1e3);

figure()
mesh(Patch,"MaxEdgeLength",meshEdge)

%% Verifica del modello analitico
% Risonanza = massimo di Re{Zin}: scansione a passo 25 MHz, poi raffinata a ~3 MHz
[fres, S] = risonanza(Patch,f,Rin);
fprintf('Modello analitico: fres = %.3f GHz (obiettivo %.3f GHz)\n', fres/1e9, f0/1e9);

figure()
rfplot(S)
hold on
xline([fL fH]/1e9,'--k'); xline(f0/1e9,':b'); yline(-10,':r')
hold off
title('Dimensioni analitiche')

%% Taratura di L
% Prima correzione: fres proporzionale a 1/(L+DeltaL); poi metodo della secante,
% fino a |fres-f0| < 5 MHz (al massimo 4 iterazioni)
Lv = L;
fv = fres;
for n = 1:4
    if abs(fv(end)-f0) < 5e6
        break
    end
    if n == 1
        L = (L + DeltaL)*fv(1)/f0 - DeltaL;
    elseif fv(end) == fv(end-1)
        break                           % secante non definita
    else
        L = Lv(end) + (f0-fv(end))*(Lv(end)-Lv(end-1))/(fv(end)-fv(end-1));
    end
    if ~aggiornaPatch(Patch,L,l1,meshEdge)
        error('Mesh non valida con L = %.2f mm', L*1e3)
    end
    Lv(end+1) = L;                      %#ok<SAGROW>
    fv(end+1) = risonanza(Patch,f,Rin); %#ok<SAGROW>
    fprintf('  iterazione %d: L = %.3f mm, fres = %.4f GHz\n', n, L*1e3, fv(end)/1e9);
end
[~, n] = min(abs(fv-f0));               % si tiene la L con fres piu' vicina a f0
L = Lv(n);

%% Adattamento: scansione della distanza feed-corto
% 8 valori tra 0.4 e 2.2 volte il valore analitico; per ciascuno si cerca il
% minimo di |S11| in f0 +/- 75 MHz (passo 5 MHz) e si sceglie il piu' profondo.
% Le posizioni troppo vicine al corto non hanno mesh valida e vengono saltate.
d = linspace(0.4*l1_ana, 2.2*l1_ana, 8);
fd = f0-75e6:5e6:f0+75e6;
S11d = NaN(size(d));
for n = 1:numel(d)
    if d(n) > L - 1e-3 || ~aggiornaPatch(Patch,L,d(n),meshEdge)
        fprintf('  d = %.2f mm: saltato\n', d(n)*1e3);
        continue
    end
    S11d(n) = min(20*log10(abs(rfparam(sparameters(Patch,fd,Rin),1,1))));
    fprintf('  d = %.2f mm: |S11|min = %.1f dB\n', d(n)*1e3, S11d(n));
end
if all(isnan(S11d))
    error('Nessuna posizione del feed valida nella scansione')
end
[~, n] = min(S11d);
l1 = d(n);

figure()
plot(d*1e3,S11d,'-o'); grid on
xlabel('distanza feed-corto [mm]'); ylabel('|S_{11}|_{min} [dB]')

%% Ritocco finale di L
% Lo spostamento del feed sposta leggermente la risonanza: stessa legge di scala
if ~aggiornaPatch(Patch,L,l1,meshEdge)
    error('Mesh non valida dopo la scansione del feed')
end
fres = risonanza(Patch,fd,Rin);
L = (L + DeltaL)*fres/f0 - DeltaL;
if ~aggiornaPatch(Patch,L,l1,meshEdge)
    error('Mesh non valida dopo il ritocco di L')
end

figure()
show(Patch)

%% Calcolo i parametri elettrici
% Frequenze piu' fitte (passo 4 MHz) vicino alla risonanza, perche' la banda e' stretta
ff = [f(f < f0-0.1e9), f0-0.1e9:4e6:f0+0.1e9, f(f > f0+0.1e9)];
S = sparameters(Patch,ff,Rin);
s11 = rfparam(S,1,1);
s11 = s11(:).';
S11dB = 20*log10(abs(s11));
Zin = Rin*(1+s11)./(1-s11);

figure()
rfplot(S)
hold on
xline([fL fH]/1e9,'--k'); xline(f0/1e9,':b'); yline(-10,':r')
hold off

figure()
plot(ff/1e9,real(Zin),ff/1e9,imag(Zin)); grid on
legend('R_{in}','X_{in}'); xlabel('f [GHz]'); ylabel('Z_{in} [\Omega]')

figure()
smithplot(S)

% Risonanza finale (massimo di Re{Zin} vicino a f0) e minimo di |S11|
vicino = find(abs(ff-f0) <= 0.1e9);
[~, n] = max(real(Zin(vicino)));
ires = vicino(n);
fres = ff(ires);
[S11min, imin] = min(S11dB);

% Banda a -10 dB: intervallo continuo attorno al minimo di |S11|
FBW = 0;
if S11min <= -10
    i1 = imin; i2 = imin;
    while i1 > 1 && S11dB(i1-1) <= -10, i1 = i1-1; end
    while i2 < numel(ff) && S11dB(i2+1) <= -10, i2 = i2+1; end
    FBW = (ff(i2)-ff(i1))/fres;
end

%% Visualizzo il diagramma di radiazione (PDF p.2)
p = PatternPlotOptions('Transparency',0.5);
figure()
pattern(Patch,fres,PatternOptions=p)
figure()
patternElevation(Patch,fres,0)          % piano E (phi = 0)
figure()
patternElevation(Patch,fres,90)         % piano H (phi = 90)

%% Visualizzo le correnti (PDF p.2)
figure()
current(Patch,fres);

%% Visualizzo il campo E (PDF p.2)
figure()
EHfields(Patch,fres)

%% Guadagno realizzato broadside ed efficienza
% Con materiali con perdite pattern restituisce il guadagno G = D*eta, quindi
% GR = D*eta*(1-|S11|^2) = G*(1-|S11|^2)
eta = efficiency(Patch,fres);
G = pattern(Patch,fres,0,90,Type="gain");       % broadside [dBi]
D = G - 10*log10(eta);                          % direttivita' [dBi]
GR = G + 10*log10(1-abs(s11(ires))^2);          % guadagno realizzato [dBi]

%% Risultati (valori per la tabella "Patch driven ottimizzata" del documento)
fprintf('\n=== STEP 1 - patch driven finale ===\n');
fprintf('L1 = %.2f mm (analitico %.2f mm)\n', L*1e3, L_ana*1e3);
fprintf('W1 = %.2f mm, h1 = %.3f mm\n', W*1e3, h*1e3);
fprintf('d (feed-corto) = %.2f mm (analitico %.2f mm)\n', l1*1e3, l1_ana*1e3);
fprintf('fres = %.3f GHz\n', fres/1e9);
fprintf('|S11|min = %.1f dB a %.3f GHz\n', S11min, ff(imin)/1e9);
fprintf('Zin(fres) = %.1f %+.1fj ohm\n', real(Zin(ires)), imag(Zin(ires)));
fprintf('FBW (-10 dB) = %.2f %%\n', FBW*100);
fprintf('Direttivita'' broadside = %.2f dBi\n', D);
fprintf('Guadagno realizzato broadside = %.2f dBi\n', GR);
fprintf('Efficienza di radiazione = %.1f %%\n', eta*100);
fprintf('L1/lambda0 = %.3f, W1/lambda0 = %.3f, h1/lambda0 = %.3f (< 0.3)\n', L/lambda0, W/lambda0, h/lambda0);

%% Salvataggio per lo step 2
Step1 = struct('L1',L,'W1',W,'h1',h,'d',l1,'fres',fres,'epsr1',epsr,'tandelta1',tandelta);
save('Step1_DrivenPatch.mat','Step1')

%% Funzioni
function ok = aggiornaPatch(Patch,L,l1,meshEdge)
% Imposta lunghezza e feed (a distanza l1 dal corto) e rigenera la mesh.
% Restituisce false se il feed e' troppo vicino al corto.
Patch.Length = L;
Patch.FeedOffset = [-L/2 + l1, 0];
try
    m = mesh(Patch,"MaxEdgeLength",meshEdge); %#ok<NASGU>
    ok = true;
catch ME
    if ~contains(ME.message,'too close')
        rethrow(ME)
    end
    ok = false;
end
end

function [fres,S] = risonanza(Patch,f,Z0)
% Frequenza del massimo di Re{Zin}: scansione su f, poi passo ~3 MHz attorno al massimo
S = sparameters(Patch,f,Z0);
s11 = rfparam(S,1,1);
[~, n] = max(real(Z0*(1+s11)./(1-s11)));
df = f(2)-f(1);
ffine = linspace(f(n)-df, f(n)+df, 2*round(df/3e6)+1);
s11 = rfparam(sparameters(Patch,ffine,Z0),1,1);
[~, n] = max(real(Z0*(1+s11)./(1-s11)));
fres = ffine(n);
end
