; Preset de iOS. game/publicar-ios.sh lo añade (con los datos de firma) a una
; copia temporal de export_presets.cfg; este archivo no contiene secretos.
; El índice debe seguir al último preset de export_presets.cfg.
[preset.4]

name="iOS"
platform="iOS"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="content/*.json, content/pages/*.json, arte/escenario.json, audio/datos/*.json, fuentes/*.txt"
exclude_filter="tests/*, tools/*, levels/*, build/*, android/*"
export_path=""
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.4.options]

custom_template/debug=""
custom_template/release=""
architectures/arm64=true
application/app_store_team_id="__TEAM_ID__"
application/bundle_identifier="__BUNDLE_ID__"
application/signature=""
application/short_version="0.1"
application/version="1"
application/export_project_only=true
application/min_ios_version="15.0"
application/targeted_device_family=2
application/provisioning_profile_uuid_debug=""
application/code_sign_identity_debug=""
application/export_method_debug=1
application/provisioning_profile_specifier_debug=""
application/code_sign_identity_release=""
application/export_method_release=0
application/provisioning_profile_specifier_release=""
application/icon_interpolation=4
