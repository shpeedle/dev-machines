# Test-only additions to the installer (nixosConfigurations.installer-test):
# SSH on with user nixos, password "test" (nix/installer/test-vm.sh), and the
# graphical installer installs the working tree that `test-vm.sh serve`
# offers instead of the published flake. Never write this image to a USB stick.
{ lib, ... }:
{
  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = lib.mkForce true;
  systemd.services.sshd.wantedBy = lib.mkForce [ "multi-user.target" ];
  users.users.nixos.initialHashedPassword = lib.mkForce "$6$devmachinestest$Q/c8oWFf7mzXVcguZSdx1sFHmSAjmAJOrVlvP0HSFRa9VPYLkfm.T/AwGpB40wfwKIean75CbT3Rt/iLBdzGV1"; # "test"
  services.cage.environment.DM_FLAKE = "http://10.0.2.2:8123/dev-machines.tar.gz";
}
