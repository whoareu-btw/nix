{ ... }:

{
  services.undervolt = {
    enable = true;
    coreOffset = -80;
    gpuOffset = -50;
    useTimer = true;
    p1 = { limit = 20; window = 20; };
  };
}
