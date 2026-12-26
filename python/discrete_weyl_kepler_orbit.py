import math
from typing import Dict, List, Tuple
import numpy as np
SIGMA_X = np.array([ [0.0, 1.0, 1.0, 0.0]], dtype=np.complex128)
SIGMA_Y = np.array([[0.0, -1.0j], [1.0j, 0.0]], dtype=np.complex128)
SIGMA_Z = np.array([ [1.0, 0.0], [0.0, -1.0]], dtype=np.complex128)
ID_2 = np.eye(2, dtype=np.complex128)
def su2_exp(vec: np.ndarray) -> np.ndarray:
"""Exact exponential map su(2) -> SU(2): exp(i * vec . sigma)."""
norm = float(np.linalg.norm(vec))
if norm < 1e-12:
return ID_2.copy()
axis = vec / norm
gen = axis [0] * SIGMA_X + axis [1] * SIGMA_Y + axis [2] * SIGMA_Z
return math.cos(norm) * ID_2 + 1.0j * math.sin(norm) * gen
def parallel_transport_s2(vel: np.ndarray, pos_old: np.ndarray, pos_new: np.ndarray) -> np.ndarray:
"""Exact Levi-Civita parallel transport of tangent vector vel from pos_old to pos_new on S^2."""
axis = np.cross(pos_old, pos_new)
sin_a = float(np.linalg.norm(axis))
if sin_a < 1e-12:
return vel - np.dot(vel, pos_new) * pos_new
k = axis / sin_a
cos_a = float(np.clip(np.dot(pos_old, pos_new), -1.0, 1.0))
v_rot = vel * cos_a + np.cross(k, vel) * sin_a + k * (np.dot(k, vel) * (1.0 - cos_a))
return v_rot - np.dot(v_rot, pos_new) * pos_new
def build_icosahedral_complex(level: int = 3):
phi = (1.0 + math.sqrt(5.0)) / 2.0
raw = [
[0, 1, phi], [0, -1, phi], [0, 1, -phi], [0, -1, -phi],
[1, phi, 0], [-1, phi, 0], [1, -phi, 0], [-1, -phi, 0],
[phi, 0, 1], [-phi, 0, 1], [phi, 0, -1], [-phi, 0, -1],
]
verts = [np.array(v, dtype=float) / np.linalg.norm(v) for v in raw]
dist = np.array([[np.linalg.norm(u - v) for v in verts] for u in verts])
elen = np.min(dist[dist > 1e-5])
faces = [
(i, j, k)
for i in range(12)
for j in range(i + 1, 12)
if abs(dist[i, j] - elen) < 1e-5
for k in range(j + 1, 12)
if abs(dist[i, k] - elen) < 1e-5 and abs(dist[j, k] - elen) < 1e-5
]
for _ in range(level):
mid = {}
def get_mid(a: int, b: int) -> int:
    key = (a, b) if a < b else (b, a)
    if key not in mid:
        m = (verts[a] + verts[b]) / 2.0
        mid[key] = len(verts)
        verts.append(m / np.linalg.norm(m))
    return mid[key]

new_faces = list()
for a, b, c in faces:
    ab, bc, ca = get_mid(a, b), get_mid(b, c), get_mid(c, a)
    new_faces.extend([(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)])
faces = new_faces
verts_arr = np.array(verts)
edge_to_idx: Dict[Tuple[int, int], int] = {}
edges: List[Tuple[int, int]] = list()
edge_to_faces: Dict[int, List[int]] = {}
for fi, (a, b, c) in enumerate(faces):
for u, v in ((a, b), (b, c), (a, c)):
key = (u, v) if u < v else (v, u)
if key not in edge_to_idx:
edge_to_idx[key] = len(edges)
edges.append(key)
ei = edge_to_idx[key]
edge_to_faces.setdefault(ei, list()).append(fi)
nbrs = np.zeros((len(faces), 3), dtype=int)
cnt = np.zeros(len(faces), dtype=int)
for ei, fl in edge_to_faces.items():
f0, f1 = fl[0], fl[1]
nbrs[f0, cnt[f0]] = f1
cnt[f0] += 1
nbrs[f1, cnt[f1]] = f0
cnt[f1] += 1
vert_faces: List[List[int]] = [list() for _ in range(len(verts_arr))]
for fi, (a, b, c) in enumerate(faces):
vert_faces[a].append(fi)
vert_faces[b].append(fi)
vert_faces[c].append(fi)
face_oriented_edges = list()
for a, b, c in faces:
loop_spec = list()
for u, v in ((a, b), (b, c), (c, a)):
key = (u, v) if u < v else (v, u)
ei = edge_to_idx[key]
orient = 1 if edges[ei] == (u, v) else -1
loop_spec.append((ei, orient))
face_oriented_edges.append(loop_spec)
face_centers = np.array(
[(verts_arr[a] + verts_arr[b] + verts_arr[c]) / np.linalg.norm(verts_arr[a] + verts_arr[b] + verts_arr[c])
for a, b, c in faces]
)
dir_vecs = np.zeros((len(faces), 3, 3), dtype=float)
for h in range(len(faces)):
c_h = face_centers[h]
for slot in range(3):
nb = nbrs[h, slot]
diff = face_centers[nb] - c_h
tang = diff - np.dot(diff, c_h) * c_h
nrm = np.linalg.norm(tang)
dir_vecs[h, slot] = tang / max(nrm, 1e-12)
return verts_arr, edges, faces, nbrs, vert_faces, face_oriented_edges, face_centers, dir_vecs
class KeplerWeylSolitonAutomaton:
def init(
self,
level: int = 3,
v0: float = 0.25,
alpha_coupling: float = 5.0,
beta_throttle: float = 3.5,
geodesic_bend: float = 0.12,
gamma_mem: float = 0.25,
eta_c: float = 0.96,
eta_uv_cap: float = 0.022,
v_max: float = 1.40,
):
assert v0 > 1.0 / 15.0
self.level = level
self.v0 = v0
self.alpha = alpha_coupling
self.beta = beta_throttle
self.geodesic_bend = geodesic_bend
self.gamma_mem = gamma_mem
self.eta = 1.0 + min(eta_uv_cap, eta_c * (4.0 ** (-level)))
self.v_max = v_max
(
    self.verts,
    self.edges,
    self.faces,
    self.nbrs,
    self.vert_faces,
    self.face_oriented_edges,
    self.face_centers,
    self.dir_vecs,
) = build_icosahedral_complex(level)

self.nv = len(self.verts)
self.ne = len(self.edges)
self.nf = len(self.faces)

K_flat = np.zeros(self.nv)
for a, b, c in self.faces:
    K_flat[a] += math.pi / 3.0
    K_flat[b] += math.pi / 3.0
    K_flat[c] += math.pi / 3.0
self.K_flat = 2.0 * math.pi - K_flat

self.U_edges = np.array([ID_2.copy() for _ in range(self.ne)])
self.rho_v = np.ones(self.nv, dtype=float)
self.ticks = 0

self.pkt_A = np.zeros(self.nf, dtype=float)
self.pkt_B = np.zeros(self.nf, dtype=float)
self.vel_A = np.zeros(3, dtype=float)
self.vel_B = np.zeros(3, dtype=float)
def inject_orbital_pair(
self,
sep_angle: float = 0.90,
tangential_speed: float = 0.75,
width: float = 0.24,
):
half = 0.5 * sep_angle
pos_A = np.array([math.sin(half), 0.0, math.cos(half)])
pos_B = np.array([-math.sin(half), 0.0, math.cos(half)])
dA = np.arccos(np.clip(self.face_centers @ pos_A, -1.0, 1.0))
dB = np.arccos(np.clip(self.face_centers @ pos_B, -1.0, 1.0))
self.pkt_A = np.exp(-((dA / width) ** 2))
self.pkt_B = np.exp(-((dB / width) ** 2))
self.pkt_A /= np.sum(self.pkt_A)
self.pkt_B /= np.sum(self.pkt_B)

self.vel_A = np.array([0.0, tangential_speed, 0.0])
self.vel_B = np.array([0.0, -tangential_speed, 0.0])
def _centroid(self, pkt: np.ndarray) -> np.ndarray:
c = np.sum(self.face_centers * pkt[:, None], axis=0)
return c / max(np.linalg.norm(c), 1e-12)
def _geodesic_velocity_update(
self,
vel_old: np.ndarray,
pos_old: np.ndarray,
pos_new: np.ndarray,
grad_K: np.ndarray,
s_bar: float,
) -> np.ndarray:
v_par = parallel_transport_s2(vel_old, pos_old, pos_new)
if self.alpha <= 0.0:
return v_par
eff_bend = self.geodesic_bend * (1.0 - s_bar)
g_tang = grad_K - np.dot(grad_K, pos_new) * pos_new
v_next = v_par + eff_bend * g_tang
v_next = v_next - np.dot(v_next, pos_new) * pos_new
speed = float(np.linalg.norm(v_next))
if speed > self.v_max:
v_next = (v_next / speed) * self.v_max
return v_next
def compute_wilson_frustration(self) -> Tuple[np.ndarray, float]:
chi_f = np.zeros(self.nf, dtype=float)
wz_sum = 0.0
for fi, loop_spec in enumerate(self.face_oriented_edges):
W = ID_2.copy()
for ei, orient in loop_spec:
U = self.U_edges[ei] if orient == 1 else self.U_edges[ei].conj().T
W = W @ U
chi_f[fi] = np.clip(1.0 - 0.5 * float(np.real(np.trace(W))), 0.0, 2.0)
wz_sum += abs(float(np.imag(np.trace(W @ SIGMA_Z))) * 0.5)
return chi_f, wz_sum
def update_geometry_and_spectral_rates(self, chi_f: np.ndarray):
self.ticks += 1
chi_v = np.array([np.mean(chi_f[self.vert_faces[v]]) for v in range(self.nv)])
delta_commit = 1.0 / (1.0 + self.beta * chi_v)
self.rho_v = (1.0 - self.gamma_mem) * self.rho_v + self.gamma_mem * delta_commit
r_v = 1.0 / np.sqrt(self.v0 + self.rho_v)
max_ratio = float(np.max(r_v) / np.min(r_v))

angle_sums = np.zeros(self.nv)
for a, b, c in self.faces:
    ra, rb, rc = r_v[a], r_v[b], r_v[c]
    lab, lbc, lca = math.sqrt(ra * rb), math.sqrt(rb * rc), math.sqrt(rc * ra)
    angle_sums[a] += math.acos(np.clip((lab**2 + lca**2 - lbc**2) / (2 * lab * lca), -1.0, 1.0))
    angle_sums[b] += math.acos(np.clip((lab**2 + lbc**2 - lca**2) / (2 * lab * lbc), -1.0, 1.0))
    angle_sums[c] += math.acos(np.clip((lbc**2 + lca**2 - lab**2) / (2 * lbc * lca), -1.0, 1.0))

K_v = 2.0 * math.pi - angle_sums
gb_over_pi = float(np.sum(K_v) / math.pi)

delta_K_f = np.zeros(self.nf)
s_f = np.zeros(self.nf)
for fi, (a, b, c) in enumerate(self.faces):
    dk = ((K_v[a] - self.K_flat[a]) + (K_v[b] - self.K_flat[b]) + (K_v[c] - self.K_flat[c])) / 3.0
    delta_K_f[fi] = dk
    s_f[fi] = np.clip((1.0 / 6.0) + (5.0 / 6.0) * math.tanh(self.alpha * dk), 1.0 / 16.0, 0.95)

return delta_K_f, s_f, max_ratio, gb_over_pi
def _advect_soliton(self, pkt: np.ndarray, vel: np.ndarray, s_f: np.ndarray) -> np.ndarray:
proj = np.einsum("hij,j->hi", self.dir_vecs, vel)
w = np.maximum(0.05, (1.0 / 3.0) + 0.55 * proj)
w /= np.sum(w, axis=1, keepdims=True)
stay = s_f * pkt
outflow = (1.0 - s_f) * pkt
next_pkt = stay.copy()
for slot in range(3):
    np.add.at(next_pkt, self.nbrs[:, slot], outflow * w[:, slot])

sharpened = np.power(np.maximum(next_pkt, 1e-18), self.eta)
return sharpened / np.sum(sharpened)
def step(self):
area_scale = 4.0 ** (self.level - 2)
for ei in range(self.ne):
u, v = self.edges[ei]
rho_A = 0.5 * (np.mean(self.pkt_A[self.vert_faces[u]]) + np.mean(self.pkt_A[self.vert_faces[v]]))
rho_B = 0.5 * (np.mean(self.pkt_B[self.vert_faces[u]]) + np.mean(self.pkt_B[self.vert_faces[v]]))
gen_vec = area_scale * np.array([20.0 * rho_A, 20.0 * rho_B, 28.0 * (rho_A * rho_B)])
self.U_edges[ei] = su2_exp(gen_vec)
chi_f, wz_sum = self.compute_wilson_frustration()
delta_K_f, s_f, max_ratio, gb_over_pi = self.update_geometry_and_spectral_rates(chi_f)

old_cA = self._centroid(self.pkt_A)
old_cB = self._centroid(self.pkt_B)

grad_at_A = np.sum((self.face_centers - old_cA) * (np.maximum(0.0, delta_K_f) * self.pkt_B)[:, None], axis=0)
grad_at_B = np.sum((self.face_centers - old_cB) * (np.maximum(0.0, delta_K_f) * self.pkt_A)[:, None], axis=0)

s_bar_A = float(np.sum(self.pkt_A * s_f))
s_bar_B = float(np.sum(self.pkt_B * s_f))

self.pkt_A = self._advect_soliton(self.pkt_A, self.vel_A, s_f)
self.pkt_B = self._advect_soliton(self.pkt_B, self.vel_B, s_f)

new_cA = self._centroid(self.pkt_A)
new_cB = self._centroid(self.pkt_B)
self.vel_A = self._geodesic_velocity_update(self.vel_A, old_cA, new_cA, grad_at_A, s_bar_A)
self.vel_B = self._geodesic_velocity_update(self.vel_B, old_cB, new_cB, grad_at_B, s_bar_B)

speed_A = float(np.linalg.norm(self.vel_A))
n_eff = float(1.0 / np.sum(self.pkt_A**2))
return max_ratio, gb_over_pi, wz_sum, speed_A, n_eff
def intrinsic_binary_observables(self) -> Tuple[float, float, float]:
"""Returns (geodesic separation rad, co-moving L_int, intrinsic relative phase psi rad)."""
cA = self._centroid(self.pkt_A)
cB = self._centroid(self.pkt_B)
sep = float(math.acos(np.clip(np.dot(cA, cB), -1.0, 1.0)))
cm = cA + cB
cm_hat = cm / max(np.linalg.norm(cm), 1e-12)
rel_pos = cA - cB
rel_vel = self.vel_A - self.vel_B
L_int = float(np.dot(cm_hat, np.cross(rel_pos, rel_vel)))

r_tang = rel_pos - np.dot(rel_pos, cm_hat) * cm_hat
r_tang /= max(np.linalg.norm(r_tang), 1e-12)

ref = np.array([1.0, 0.0, 0.0]) - np.dot(np.array([1.0, 0.0, 0.0]), cm_hat) * cm_hat
if np.linalg.norm(ref) < 1e-6:
    ref = np.array([0.0, 1.0, 0.0]) - np.dot(np.array([0.0, 1.0, 0.0]), cm_hat) * cm_hat
e1 = ref / np.linalg.norm(ref)
e2 = np.cross(cm_hat, e1)
psi = float(math.atan2(np.dot(r_tang, e2), np.dot(r_tang, e1)))
return sep, L_int, psi
def run_kepler_comoving_suite(level: int = 3, steps: int = 1200):
sim = KeplerWeylSolitonAutomaton(
level=level,
alpha_coupling=5.0,
beta_throttle=3.5,
geodesic_bend=0.12,
gamma_mem=0.25,
eta_c=0.96,
eta_uv_cap=0.022,
v_max=1.40,
)
sim.inject_orbital_pair(sep_angle=0.90, tangential_speed=0.75)
_, _, prev_psi = sim.intrinsic_binary_observables()
cum_psi = 0.0
print(f"=== Co-Moving Keplerian/Weyl Soliton Orbit (L{level}: {sim.nf} faces, eta*={sim.eta:.5f}) ===")
print(f"{'Tick':>4} | {'Sep (rad)':>9} | {'Intrinsic Psi':>13} | {'Revs':>6} | {'||v_A||':>7} | {'L_int':>8} | {'sum|Wz|':>7} | {'r_max/r_min':>11} | {'GB/pi':>14}")
print("-" * 100)
for t in range(1, steps + 1):
max_ratio, gb_pi, wz_sum, speed_A, n_eff = sim.step()
sep, L_int, psi = sim.intrinsic_binary_observables()
d_psi = (psi - prev_psi + math.pi) % (2.0 * math.pi) - math.pi
cum_psi += d_psi
prev_psi = psi
if t == 1 or t % 100 == 0:
    print(
        f"{t:4d} | {sep:9.4f} | {math.degrees(cum_psi):+12.2f}° | {cum_psi / (2*math.pi):6.2f} | "
        f"{speed_A:7.3f} | {L_int:+8.4f} | {wz_sum:7.3f} | {max_ratio:10.4f}<4 | {gb_pi:14.12f}"
    )
if name == "main":
run_kepler_comoving_suite(level=3, steps=1200) 
