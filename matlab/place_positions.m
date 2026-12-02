function C = place_positions(P)
%PLACE_POSITIONS  The 12 cell targets on the glass, in fill order.
%   C is a 12-by-5 matrix: [n row col x y]; yaw is P.placeYawDeg for every cell.
%   Pitch = cell size + gap (91+2 = 93 mm in x, 182+2 = 184 mm in y), grid centred on the glass.
pitchX = P.cellW + P.gap;      % cells are turned 90 deg: their width lies along x
pitchY = P.cellL + P.gap;
C = zeros(P.rows * P.cols, 5); n = 0;
for r = 1:P.rows
    for c = 1:P.cols
        n = n + 1;
        x = P.glassXY(1) + (c - (P.cols + 1) / 2) * pitchX;
        y = P.glassXY(2) + ((P.rows + 1) / 2 - r) * pitchY;   % row 1 = far row (larger y)
        C(n, :) = [n r c x y];
    end
end
end
