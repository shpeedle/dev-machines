# Test-only additions to the installer (nixosConfigurations.installer-test):
# SSH on, user nixos with password "test", and the wizard doesn't start by
# itself, so nix/installer/test-vm.sh can run it with an answers file.
# Never write this image to a USB stick.
{ lib, ... }:
{
  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = lib.mkForce true;
  systemd.services.sshd.wantedBy = lib.mkForce [ "multi-user.target" ];
  users.users.nixos.initialHashedPassword = lib.mkForce "$6$devmachinestest$Q/c8oWFf7mzXVcguZSdx1sFHmSAjmAJOrVlvP0HSFRa9VPYLkfm.T/AwGpB40wfwKIean75CbT3Rt/iLBdzGV1"; # "test"
  environment.etc."dm-install-no-autostart".text = "";
}
