"""Distributed formation-error computation."""

from __future__ import annotations

import numpy as np

from usv_sim.utils.angles import rot2


def default_offsets() -> np.ndarray:
    """Return 4 follower offsets as a 4x2 array in the leader body frame."""
    return np.array([[-8.0, 0.0], [-16.0, 6.0], [-16.0, -6.0], [-24.0, 0.0]], dtype=float)


def default_topology() -> tuple[np.ndarray, np.ndarray, list[tuple[int, int]]]:
    """Return A, b, and directed communication edges using node 0 as leader."""
    A = np.zeros((4, 4), dtype=float)
    A[1, 0] = 1.0
    A[2, 0] = 1.0
    A[3, 1] = 1.0
    A[3, 2] = 1.0
    b = np.array([1.0, 0.0, 0.0, 0.0], dtype=float)
    edges = [(0, 1), (1, 2), (1, 3), (2, 4), (3, 4)]
    return A, b, edges


def compute_formation_error(
    agent_id: int,
    own_position: np.ndarray,
    used_neighbor_states: dict[int, np.ndarray],
    used_leader_state: np.ndarray | None,
    psi_ref: float,
    offsets: np.ndarray,
    A: np.ndarray,
    b: np.ndarray,
) -> np.ndarray:
    """Compute the distributed position formation error for one follower."""
    idx = agent_id - 1
    R = rot2(psi_ref)
    e = np.zeros(2, dtype=float)
    own_position = np.asarray(own_position, dtype=float)

    for j_idx in range(A.shape[1]):
        weight = A[idx, j_idx]
        if weight <= 0.0:
            continue
        sender_id = j_idx + 1
        p_j = used_neighbor_states[sender_id][:2]
        delta_ij = offsets[idx] - offsets[j_idx]
        e += weight * ((own_position - p_j) - R @ delta_ij)

    if b[idx] > 0.0:
        if used_leader_state is None:
            raise ValueError(f"Agent {agent_id} needs leader data but none was supplied.")
        e += b[idx] * ((own_position - used_leader_state[:2]) - R @ offsets[idx])
    return e


def desired_positions(leader_eta: np.ndarray, offsets: np.ndarray) -> np.ndarray:
    """Return desired follower positions for diagnostics and plotting."""
    R = rot2(float(leader_eta[2]))
    return np.asarray([leader_eta[:2] + R @ delta for delta in offsets], dtype=float)
