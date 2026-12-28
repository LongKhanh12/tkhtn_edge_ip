from pathlib import Path
import vitis
root=Path(__file__).resolve().parent.parent
client=vitis.create_client()
try:
    client.set_workspace(str(root/'workspace'))
    platform=client.create_platform_component(name='edge_custom_platform',hw_design=str(root/'export/edge_custom.xsa'),cpu='microblaze_0',os='standalone',domain_name='standalone_microblaze_0',generate_dtb=False)
    domain=platform.get_domain('standalone_microblaze_0')
    domain.set_config('os','standalone_stdout','axi_uartlite_0')
    domain.set_config('os','standalone_stdin','axi_uartlite_0')
    platform.build()
    app=client.create_app_component(name='edge_custom_app',platform=client.find_platform_in_repos('edge_custom_platform'),domain='standalone_microblaze_0',template='empty_application')
    app.import_files(from_loc=str(root/'vitis'),files=['main.c'],dest_dir_in_cmp='src')
    app.build()
    elfs=list((root/'workspace/edge_custom_app').rglob('*.elf'))
    if not elfs: raise RuntimeError('ELF not produced')
    print('CUSTOM_AXI_VITIS_BUILD_PASS',*elfs,sep='\n')
finally:
    vitis.dispose()

