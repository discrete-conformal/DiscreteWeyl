import torch
import torch.nn as nn
from pytorch.kam_stabilizer import HybridKAMStabilizer


def run_benchmark(dim: int = 64, depth: int = 48, batch_size: int = 32):
    torch.manual_seed(42)
    kam = HybridKAMStabilizer(dim=dim, energy_ceiling=100.0)
    x_coherent = torch.randn(batch_size, dim, requires_grad=True)
    with torch.no_grad():
        x_coherent[0, 0] = 500.0

    y = kam(x_coherent)
    y.sum().backward()

    in_l2 = x_coherent[0].norm().item()
    out_l2 = y[0].norm().item()
    peak_in = x_coherent[0].abs().max().item()
    peak_out = y[0].abs().max().item()

    print("=== 1. Single-Layer Spike Folding (energy_ceiling=100.0) ===")
    print(f"L2 Energy : {in_l2:.4f} -> {out_l2:.4f} (diff = {abs(in_l2 - out_l2):.2e})")
    print(f"Peak Chan : {peak_in:.4f} -> {peak_out:.4f} ({peak_in / peak_out:.2f}x dispersion)")
    print(f"Grad L2   : {x_coherent.grad[0].norm().item():.4f}\n")

    def test_deep_stack(norm_type: str):
        torch.manual_seed(7)
        layers = []
        for idx in range(depth):
            lin = nn.Linear(dim, dim, bias=False)
            nn.init.orthogonal_(lin.weight)
            layers.append(lin)
            if norm_type == "layernorm":
                layers.append(nn.LayerNorm(dim))
            elif norm_type == "rmsnorm":
                layers.append(nn.RMSNorm(dim))
            elif norm_type == "kam":
                layers.append(HybridKAMStabilizer(dim=dim, layer_index=idx, energy_ceiling=10.0))

        net = nn.Sequential(*layers)
        x = torch.randn(batch_size, dim, requires_grad=True)
        with torch.no_grad():
            x[:, 0] += 25.0

        out = net(x)
        loss = (out * torch.linspace(-1.0, 1.0, dim)).sum()
        loss.backward()

        sig_ratio = out.norm(dim=-1).mean().item() / x.norm(dim=-1).mean().item()
        grad_norm = x.grad.norm(dim=-1).mean().item()
        max_act = out.abs().max().item()
        return sig_ratio, max_act, grad_norm

    print(f"=== 2. {depth}-Layer Deep Orthogonal Stack (Input Outlier = +25.0) ===")
    print(f"{'Method':<12} | {'Out/In L2 Ratio':<16} | {'Max Activation':<15} | {'Input Grad L2'}")
    print("-" * 64)
    for name in ("layernorm", "rmsnorm", "kam"):
        ratio, max_a, g_norm = test_deep_stack(name)
        print(f"{name:<12} | {ratio:<16.4f} | {max_a:<15.4f} | {g_norm:.4f}")


if __name__ == "__main__":
    run_benchmark()
