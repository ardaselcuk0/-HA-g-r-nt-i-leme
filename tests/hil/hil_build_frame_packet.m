function pkt = hil_build_frame_packet(img, thresh)
%HIL_BUILD_FRAME_PACKET  Bir goruntuyu FPGA'ya gonderilecek bayt dizisine cevirir.
%
%   pkt = hil_build_frame_packet(img, thresh)
%
%   img    : HxW uint8 gri goruntu (H ve W, hil_top.v parametreleriyle ayni olmali)
%   thresh : esik degeri (0-255)
%   pkt    : 1x(2+H*W) uint8 satir vektoru = [0xA5, thresh, pikseller...]
%
%   Pikseller kameranin gonderdigi sirayla, satir satir dizilir.

if ~isa(img, 'uint8')
    error('img uint8 olmali.');
end
img_t = img.';                       % satir oncelikli siralama icin devrik
pkt = [uint8(165), uint8(thresh), reshape(img_t, 1, [])];   % 165 = 0xA5
end
