function [ok, msg] = check_offline_assets(root)
%CHECK_OFFLINE_ASSETS  The world must not need internet: no http/webots:// references in the
%   world or in webots/assets/**/*.proto, and every relative file they name must exist.
%   (Texture names built by JavaScript inside a PROTO are checked by opening the world in
%   Webots: tests/webots_bridge/world_check.sh.)
files = [{fullfile(root, 'webots', 'worlds', 'solar_cell_layup.wbt')}, list_protos(fullfile(root, 'webots', 'assets'))];
web = 0; missing = {};
for k = 1:numel(files)
    txt = fileread(files{k});
    web = web + numel(strfind(txt, 'webots://')) + numel(strfind(txt, 'raw.githubusercontent'));
    refs = regexp(txt, '"([^"\s%]+\.(proto|obj|dae|stl|jpg|jpeg|png|hdr))"', 'tokens');
    for r = 1:numel(refs)
        ref = refs{r}{1};
        if strncmp(ref, 'http', 4), continue; end
        f = fullfile(fileparts(files{k}), ref);
        if ~exist(f, 'file'), missing{end+1} = ref; end %#ok<AGROW>
    end
end
ok = web == 0 && isempty(missing);
msg = sprintf('(%d files scanned, %d web references, %d missing)', numel(files), web, numel(missing));
if ~isempty(missing), msg = [msg ' first missing: ' missing{1}]; end
end

function list = list_protos(d)
list = {};
items = dir(d);
for k = 1:numel(items)
    if any(strcmp(items(k).name, {'.', '..'})), continue; end
    p = fullfile(d, items(k).name);
    if items(k).isdir
        list = [list, list_protos(p)]; %#ok<AGROW>
    elseif numel(items(k).name) > 6 && strcmp(items(k).name(end-5:end), '.proto')
        list{end+1} = p; %#ok<AGROW>
    end
end
end
