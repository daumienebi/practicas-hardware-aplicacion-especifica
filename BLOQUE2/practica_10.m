% Práctica 10: Procesado en tiempo real
% Script para la realización de un Chroma Key en tiempo real utilizando un 
% fondo arbitrario

%% Seleccionar el dispositivo de captura y crear un menú de opciones para 
% escoger la resolución de la imagen capturada por la cámara.

% Selección Camara :
disp('Dispositivos detectados:')
info = webcamlist;
nDEV = size(info,1);
for i = 1:nDEV
    nombre = info{i};
    disp(['[' num2str(i) '] ' nombre])
end
dID = input('> Selecciona dispositivo: [1]? ');
if(isempty(dID))
    dID = 1;
end

% Selección Resolución :
cam = webcam(dID);
formatosDisponibles = cam.AvailableResolutions;
nResoluciones = size(formatosDisponibles,2); %2 para acceder a las columnas
for i = 1:nResoluciones
    nombreResolucion = formatosDisponibles{i};
    disp(['[' num2str(i) ']' nombreResolucion])
end
rID = input('> Selecciona la resolución :');
if(isempty(rID))
    rID = 1;
end
formato = cam.AvailableResolutions{rID};
% asignamos el formato a la camara
set(cam,"Resolution",formato);

%% Seleccionar el fichero con la imagen del nuevo fondo. Se pueden utilizar
% las imágenes im21.jpg o im22.jpg. Hay que tener en cuenta que el tamaño 
% de la imagen del nuevo fondo debe coincidir con la resolución de la 
% imagen capturada. Para ello se puede utilizar la función imresize:
% B = imresize(A,[numrows numcols]): Devuelve en la imagen B la imagen A
% reescalada según el número de filas y columnas especificado por [numrows
% numcols]. Es conveniente comprobar que no hay valores fuera del rango.

fichero_img = uigetfile({'*.jpg'},'Selecciona im22.jpg o im21.jpg');
img_fondo = im2double(imread(fichero_img));

%% Capturar una imagen que contenga únicamente el fondo que se desea 
%  eliminar.
preview(cam);
pause(2); % Esperamos 2 segundos para estabilizar la iluminación

% Si tu cámara soporta estas propiedades (compruébalo con set(cam)),
% descomenta las dos líneas siguientes para evitar cambios de luz automáticos:
% set(cam, 'ExposureMode', 'manual');
% set(cam, 'WhiteBalanceMode', 'manual');

disp('Pulsa una tecla para capturar el fondo que se desea eliminar...');
pause
fondo_eliminar = im2double(snapshot(cam));
[filas, columnas, x] = size(fondo_eliminar);

% Ajustar tamano del nuevo fondo y comprobar que no hay valores fuera de rango
nuevo_fondo = imresize(img_fondo, [filas columnas]);
nuevo_fondo(nuevo_fondo > 1) = 1;
nuevo_fondo(nuevo_fondo < 0) = 0;

Rf = fondo_eliminar(:,:,1);
Gf = fondo_eliminar(:,:,2);
Bf = fondo_eliminar(:,:,3);

Rn = nuevo_fondo(:,:,1);
Gn = nuevo_fondo(:,:,2);
Bn = nuevo_fondo(:,:,3);

%% Pedir el número de imágenes que se van capturar y fijar la velocidad 
% de reproducción del archivo de vídeo final.
nImg = input('Introduce el número de imágenes a capturar [ej. 100]: ');
if isempty(nImg)
    nImg = 100;
end
fps_reproduccion = input(['Velocidad de reproduccion del video final (fps)' ...
    ' [ej. 24]: ']);
if isempty(fps_reproduccion)
    fps_reproduccion = 24;
end
salida = 'chroma_tiempo_real.avi';
Wobj = VideoWriter(salida);
set(Wobj, 'FrameRate', fps_reproduccion);
open(Wobj);

%% Iniciar el proceso del efecto chroma para cada uno de los fotogramas 
% capturados. Se debe mostrar en una misma ventana cada imagen capturada y 
% la imagen procesada.
umbral = 0.45;
se = strel('disk', 5);

figure
inicio = tic;

for i = 1:nImg
    frame1 = im2double(snapshot(cam));
    R = frame1(:,:,1);
    G = frame1(:,:,2);
    B = frame1(:,:,3);

    % Distancia de color respecto al fondo capturado
    dist = abs(R - Rf) + abs(G - Gf) + abs(B - Bf);
    alpha = dist > umbral;
    alpha = bwareaopen(alpha, 500);
    alpha = imclose(alpha, se);
    alpha = imfill(alpha, 'holes');

    % Composicion con el nuevo fondo
    Rc = R .* alpha + Rn .* (1 - alpha);
    Gc = G .* alpha + Gn .* (1 - alpha);
    Bc = B .* alpha + Bn .* (1 - alpha);
    frame2 = cat(3, Rc, Gc, Bc);

    writeVideo(Wobj, frame2);

    subplot(1,2,1), imshow(frame1), title(['Frame capturado #' num2str(i)])
    subplot(1,2,2), imshow(frame2), title('Frame procesado')
    drawnow
end

% Limpieza
tiempo_total = toc(inicio);
closePreview(cam);
close(Wobj);
delete(cam);

%% Calcular el rendimiento del sistema expresado en frames/segundo (fps).
fps_sistema = nImg / tiempo_total;

disp(['Tiempo total: ' num2str(tiempo_total) ' s'])
disp(['Rendimiento del sistema: ' num2str(fps_sistema) ' fps'])
disp(['Velocidad de reproduccion: ' num2str(fps_reproduccion) ' fps'])

%% A partir del rendimiento anterior y de la velocidad de reproducción 
% establecida, ¿cuál será la aceleración del vídeo final? 
aceleracion = fps_reproduccion / fps_sistema;
disp(['Aceleracion del video final: ' num2str(aceleracion)])