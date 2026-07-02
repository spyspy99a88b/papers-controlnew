---
title: "AI 快速阅读: 2026 Automatica / IEEE TAC 控制论文 - 面向 USV/ASV 编队方向"
date: 2026-07-02
workspace: "C:/Users/Administrator/Documents/顶刊论文"
corpus_status:
  unique_local_papers: 23
  duplicate_pdfs: 3
  missing_from_user_list: 2
  note: "本文件主速读卡基于原 TAC/Automatica 15 篇全文生成；补充索引另收 8 篇 USV/ASV 事件触发与量化相关全文。"
---

# AI 快速阅读: USV/ASV 编队控制可缝合文献包

## 0. 先看结论

本地已经整理成五个主要目录:

- `01_Automatica_2026/`: Automatica 可用论文 8 篇。
- `02_IEEE_TAC_2026/`: IEEE TAC 可用论文 7 篇，另补 T4 IEEE 正式版 1 份。
- `03_USV_ASV_quantization_event_triggered/`: USV/ASV 事件触发与量化相关全文 7 篇。
- `04_USV_ASV_event_triggered_formation/`: USV/ASV 事件触发编队相关全文 1 篇。
- `90_Duplicates/`: 重复 PDF 3 份，已保留但不纳入重复阅读。

后续按你新给的 USV/ASV 事件触发与量化清单，已追加一份补充索引:

- [supplement_USV_ASV_event_quantization.md](supplement_USV_ASV_event_quantization.md): 记录新增全文 PDF、已核验 DOI 但需权限下载的核心论文，以及下一步下载优先级。

当前目录没有找到以下两篇:

- A1: `Hierarchical optimal event-triggered framework for robust formation control of underactuated ASVs`
- T7: `LMI-Based Nonlinear Control via Implicit Lyapunov Function for Finite-Time Stabilization`

因此，本文件的主速读卡仍是原始 15 篇本地全文；新增 8 篇 USV/ASV 事件触发与量化论文已在补充索引中单独整理。若后续补下载 A1/T7，可把它们放入对应目录，再补一版速读。

最适合你方向的三条论文缝合路线:

1. 通信受限鲁棒安全 USV 编队: `Q1/Q3 + A3 + A4 + T1 + T3 + T6`
   - 关键词: underactuated USV/ASV, event-triggered, quantization, packet loss, large delay, DoS, CBF, collision avoidance。
   - 最像顶刊选题: “通信约束与 DoS 攻击下欠驱动 USV 编队的安全事件触发控制”。

2. 底层鲁棒容错 + 上层网络安全编队: `A2 + T2 + A3 + T5`
   - 关键词: actuator fault, external disturbance, adaptive/backstepping, dynamic gains, safe mode, HMM DoS。
   - 最像顶刊选题: “未知扰动与执行器故障下抗 DoS 的 USV 编队跟踪控制”。

3. 数据驱动安全预测控制: `A6 + A7 + A9 + A8 + T8`
   - 关键词: data-driven MPC, UIO, PCBF, Koopman/SafEDMD, online optimization, constrained control。
   - 最像顶刊选题: “数据驱动安全 MPC/CBF 用于不确定 USV 编队避碰与能耗优化”。

我建议主线不要贪多。最稳的组合是:

`Q1/Q3` 做 USV 量化编队本体，`A3/A4/T3` 做安全与抗攻击编队骨架，`T1/T6` 做通信受限与估计层，`A2/T2` 做 USV 动力学底层鲁棒容错。

## 1. 语料库清单

| ID | 本地状态 | 论文 | 本地 PDF |
|---|---|---|---|
| A1 | 缺失 | Hierarchical optimal event-triggered framework for robust formation control of underactuated ASVs | 未找到 |
| A2 | 已读 | Robust adaptive fault-tolerant control for a class of autonomous underwater vehicles | [PDF](01_Automatica_2026/A2_Sminus_AUV_robust_adaptive_fault_tolerant_control.pdf) |
| A3 | 已读 | Asynchronous resilient collision-free formation control for nonlinear MASs under DoS attacks | [PDF](01_Automatica_2026/A3_Aplus_DoS_collision_free_formation_nonlinear_MAS.pdf) |
| A4 | 已读 | Distributed safety-critical control of nonlinear multi-agent systems | [PDF](01_Automatica_2026/A4_Aplus_distributed_safety_critical_control_CBF_MAS.pdf) |
| A5 | 已读 | Resilient fixed-time cooperative output regulation of heterogeneous linear MASs under DoS attacks over detail-balanced directed graphs | [PDF](01_Automatica_2026/A5_A_fixed_time_COR_heterogeneous_linear_MAS_DoS.pdf) |
| A6 | 已读 | Robust data-driven min-max model predictive control with unknown-input observers | [PDF](01_Automatica_2026/A6_A_robust_data_driven_minmax_MPC_UIO.pdf) |
| A7 | 已读 | A multiobjective approach to robust predictive control barrier functions for discrete-time systems | [PDF](01_Automatica_2026/A7_A_robust_predictive_control_barrier_functions.pdf) |
| A8 | 已读 | Online convex optimization for constrained control of nonlinear systems | [PDF](01_Automatica_2026/A8_B_online_convex_optimization_constrained_nonlinear_control.pdf) |
| A9 | 已读 | SafEDMD: A Koopman-based data-driven controller design framework for nonlinear dynamical systems | [PDF](01_Automatica_2026/A9_B_SafEDMD_Koopman_data_driven_control.pdf) |
| T1 | 已读 | Periodic Event-Triggered Quantized Control for Nonlinear Systems With Packet Losses and Large Transmission Delays | [PDF](02_IEEE_TAC_2026/T1_S_PETQC_nonlinear_NCS_packet_loss_delay_quantization.pdf) |
| T2 | 已读 | Event-Triggered Dynamic Gains-Based Control of Nonlinear Systems | [PDF](02_IEEE_TAC_2026/T2_S_event_triggered_dynamic_gains_nonlinear_control.pdf) |
| T3 | 已读 | Robust Safety-Critical Control of Uncertain Nonlinear Systems With DoS Attacks | [PDF](02_IEEE_TAC_2026/T3_A_robust_safety_critical_control_uncertain_nonlinear_DoS.pdf) |
| T4 | 已读 | Resilient Global Practical Fixed-Time Cooperative Output Regulation of Uncertain Nonlinear MASs Subject to DoS Attacks | [PDF](02_IEEE_TAC_2026/T4_A_fixed_time_COR_uncertain_nonlinear_MAS_DoS.pdf); [IEEE 正式版](02_IEEE_TAC_2026/T4_official_2026_TAC_fixed_time_COR_uncertain_nonlinear_MAS_DoS.pdf) |
| T5 | 已读 | HMM-Based Secure Control of Multiagent Systems Under DoS Attacks | [PDF](02_IEEE_TAC_2026/T5_B_HMM_secure_control_MAS_DoS.pdf) |
| T6 | 已读 | Event-Triggered Distributed Hierarchical Secure Estimation Under DoS Attacks | [PDF](02_IEEE_TAC_2026/T6_B_event_triggered_hierarchical_secure_estimation_DoS.pdf) |
| T7 | 缺失 | LMI-Based Nonlinear Control via Implicit Lyapunov Function for Finite-Time Stabilization | 未找到 |
| T8 | 已读 | Communication-Efficient Distributed Online Nonconvex Optimization With Time-Varying Constraints | [PDF](02_IEEE_TAC_2026/T8_B_distributed_online_nonconvex_optimization_time_varying_constraints.pdf) |

## 2. 推荐阅读顺序

第一轮只读最能直接写进 USV 编队论文的:

1. `T1`: 通信受限最硬，量化、丢包、大时延、周期事件触发都在一篇里。
2. `A3`: 抗 DoS + 无碰撞编队，最容易迁移到 USV 编队安全问题。
3. `A4`: 分布式 CBF 安全控制，处理有限感知和时变边，是避碰核心。
4. `T3`: 不确定非线性系统 + DoS + 安全关键控制，可做安全约束证明工具。
5. `T6`: 分布式层级安全估计，而且有真实 USV tracking 实验，是很好的应用证据。
6. `A2`: AUV 鲁棒自适应容错，可迁移到 USV 的推进器损失和外扰。
7. `T2`: 动态增益事件触发，适合底层非线性控制器增强。

第二轮读可作为补强理论或扩展方向的:

`T5, T4, A5, A7, A6, A9, A8, T8`

## 3. 每篇论文速读卡

### A2 - Robust adaptive fault-tolerant control for a class of autonomous underwater vehicles

- 来源: Automatica 188 (2026), Article 112912. DOI: `10.1016/j.automatica.2026.112912`
- 本地文件: [A2 PDF](01_Automatica_2026/A2_Sminus_AUV_robust_adaptive_fault_tolerant_control.pdf)
- 一句话: 面向 AUV 轨迹跟踪，在不确定质量/惯量/阻尼、外部扰动、执行器效率损失下，用鲁棒自适应 backstepping 保证全局一致最终有界。
- 问题设定: AUV trajectory tracking，未知模型参数包括 mass, inertia, damping, actuator loss of effectiveness，外扰有界。
- 方法核心: 用一个 body-frame 固定点减少 backstepping 迭代次数；设计 thrust force 和 torque 两类控制律；未知参数与扰动通过估计律和 projection function 处理。
- 理论保证: Theorem 1 给出误差 `z1, z2` 进入零邻域并保持 GUUB；估计参数有界。
- 关键假设: 质量和惯量矩阵对角且常值；外扰有界；重力与浮力合力为零；期望轨迹三阶导有界。
- 对 USV/ASV 怎么用: 可迁移到底层欠驱动 USV 轨迹跟踪控制，作为推进器效率损失、海流扰动、参数不确定时的鲁棒容错模块。
- 可缝点: 与 `A3/A4/T3` 上层安全编队结合，形成“安全编队外环 + 容错轨迹跟踪内环”。
- 风险点: 原文是 AUV，不是 ASV；若用于 USV，需重新写 3-DOF 平面动力学、欠驱动约束和海面扰动模型。

### A3 - Asynchronous resilient collision-free formation control for nonlinear MASs under DoS attacks

- 来源: Automatica 183 (2026), Article 112619. DOI: `10.1016/j.automatica.2025.112619`
- 本地文件: [A3 PDF](01_Automatica_2026/A3_Aplus_DoS_collision_free_formation_nonlinear_MAS.pdf)
- 一句话: 针对非线性 MAS 在 DoS 攻击下的异步弹性无碰撞编队，设计分布式观测器和 backstepping 控制器，保证编队误差趋零并避碰。
- 问题设定: leader-follower nonlinear MAS，DoS 会破坏通信并引入 detection delays，目标是 formation tracking 和 collision avoidance。
- 方法核心: 异步 resilient distributed observer 估计 leader 输出；两个 high-order filters 解决虚拟控制不可微；barrier Lyapunov/artificial potential 风格实现避碰。
- 理论保证: Theorem 1 给出 observer 估计误差渐近趋零且估计信号无碰撞；Theorem 2 给出 formation tracking errors 趋零与避碰目标实现。
- 关键假设: DoS 攻击持续时间和频率满足平均约束；初始无碰撞；参考信号本身无碰撞；检测延迟上界进入收敛条件。
- 对 USV/ASV 怎么用: 这是抗 DoS 无碰撞编队的直接框架，可把 agent 动力学换成 USV/ASV 欠驱动动力学，把 leader 输出换成期望航迹或虚拟 leader。
- 可缝点: 与 `T1` 结合加入量化、丢包、大时延；与 `A4/T3` 结合把避碰证明升级为 CBF/safety-critical。
- 风险点: 原文是一般 nonlinear MAS/EL 系统，不处理海洋载体的欠驱动、输入饱和、推进器故障。

### A4 - Distributed safety-critical control of nonlinear multi-agent systems

- 来源: Automatica 183 (2026), Article 112634. DOI: `10.1016/j.automatica.2025.112634`
- 本地文件: [A4 PDF](01_Automatica_2026/A4_Aplus_distributed_safety_critical_control_CBF_MAS.pdf)
- 一句话: 针对二阶非线性 MAS 的 individual constraints 和 inter-agent constraints，设计局部 Lipschitz 分布式安全控制律，解决有限感知和时变通信边带来的安全证明问题。
- 问题设定: 多智能体避碰/约束保持，通信网络随位置和有限感知范围变化。
- 方法核心: 用 truncated function 平滑地添加/删除邻接边；安全控制只在邻居进入 boundary set 时生效；构造连续可微 CBF 证明整体前向不变性。
- 理论保证: 在 relaxed feasibility condition 下，保证安全集 forward invariance；nominal controller 可负责 consensus, formation, position swapping 等任务。
- 关键假设: CBF 条件只需在 boundary area 检查，但仍需构造满足条件的 `Bi(xi,xj)`。
- 对 USV/ASV 怎么用: 可作为 USV 多艇编队避碰和安全距离约束的 CBF 层，尤其适合有限感知半径、通信边随距离切换的场景。
- 可缝点: 与 `A3` 的 DoS 编队结合，补强避碰证明；与 `A7` 的 predictive CBF 结合处理离散时间和 MPC；与 `T3` 结合处理 DoS 下的安全采样。
- 风险点: 原文不考虑网络攻击，也不直接处理欠驱动动力学；需要证明 CBF 层与 USV 底层 tracking control 的相容性。

### A5 - Resilient fixed-time cooperative output regulation of heterogeneous linear MASs under DoS attacks over detail-balanced directed graphs

- 来源: Automatica 185 (2026), Article 112836. DOI: `10.1016/j.automatica.2026.112836`
- 本地文件: [A5 PDF](01_Automatica_2026/A5_A_fixed_time_COR_heterogeneous_linear_MAS_DoS.pdf)
- 一句话: 异构线性 MAS 在 DoS 攻击和 detail-balanced directed graph 下，分布式 fixed-time observer + controller 实现 cooperative output regulation。
- 问题设定: 异构线性 agent 跟踪外部 exosystem 并抑制扰动，通信图有 DoS 攻击。
- 方法核心: 先设计 resilient fixed-time observer 估计 exosystem，再基于 observer 设计 fixed-time controller。
- 理论保证: regulated output 在固定时间收敛到零；settling time 上界与初值无关且显式给出。
- 关键假设: directed graph 强连通且 detail-balanced；connectivity-broken DoS 的持续时间与频率有界；regulator equations 可解。
- 对 USV/ASV 怎么用: 更适合异构 USV/UUV 协同输出调节的线性化模型，作为 fixed-time 收敛理论来源。
- 可缝点: 与 `T4` 比较，A5 是线性异构 + directed graph，T4 是不确定非线性 + practical fixed-time。
- 风险点: 线性模型和 detail-balanced 图限制较强；若写欠驱动 USV，需要解释为什么可线性化或只用于外层协调层。

### A6 - Robust data-driven min-max model predictive control with unknown-input observers

- 来源: Automatica 189 (2026), Article 113010. DOI: `10.1016/j.automatica.2026.113010`
- 本地文件: [A6 PDF](01_Automatica_2026/A6_A_robust_data_driven_minmax_MPC_UIO.pdf)
- 一句话: 未知 LTI 系统在未知过程扰动下，用 data-driven UIO 做状态估计，再用 data-driven min-max MPC 做鲁棒控制。
- 问题设定: 系统矩阵未知、输出测量有噪声、过程扰动未知但有界，需要 output feedback MPC。
- 方法核心: 数据驱动 UIO 保证估计误差渐近收敛；基于估计状态建立 min-max MPC；用 SDP 计算最优输入。
- 理论保证: recursive feasibility 和 closed-loop robust stability。
- 关键假设: 系统 LTI；扰动上界已知；输入/输出/状态离线数据满足 rank condition；未知输入矩阵结构有一定已知性。
- 对 USV/ASV 怎么用: 可作为 USV 数据驱动鲁棒 MPC 的技术底座，尤其适合“模型不准 + 海流扰动 + 传感测量”的场景。
- 可缝点: 与 `A7` 的 PCBF 结合形成安全鲁棒 MPC；与 `T6` 的分布式估计结合做多艇状态估计。
- 风险点: 目前是线性 LTI；要写 USV 非线性，需要局部线性化、Koopman lifting 或改成 nonlinear data-driven MPC。

### A7 - A multiobjective approach to robust predictive control barrier functions for discrete-time systems

- 来源: Automatica 189 (2026), Article 113009. DOI: `10.1016/j.automatica.2026.113009`
- 本地文件: [A7 PDF](01_Automatica_2026/A7_A_robust_predictive_control_barrier_functions.pdf)
- 一句话: 用 robust predictive CBF 的下降约束，同时优化主控制目标并保证状态收敛到目标安全集。
- 问题设定: 离散时间非线性系统，有 bounded persistent disturbances，需要 robust asymptotic stability of target set。
- 方法核心: PCBF 定义为 slack minimization 的最优值函数；用 RPI set 做 constraint tightening；先求最小违反，再优化目标，可化成 multiobjective/single optimization。
- 理论保证: Algorithm 1 的优化问题递归可行；目标安全集 robust asymptotically stable。
- 关键假设: 需要已知 terminal CBF、RPI set 和相应 feedback controller；离散时间模型。
- 对 USV/ASV 怎么用: 适合做 USV 避障、航道约束、安全距离、靠泊/会遇规则约束的 MPC-CBF 外层。
- 可缝点: 与 `A4/T3` 的 CBF 安全层互补；与 `A6` 的 data-driven MPC 结合形成“数据驱动鲁棒预测 CBF”。
- 风险点: 计算复杂度和 terminal CBF/RPI 设计是难点；海洋机器人实时性需要额外说明。

### A8 - Online convex optimization for constrained control of nonlinear systems

- 来源: Automatica 188 (2026), Article 112916. DOI: `10.1016/j.automatica.2026.112916`
- 本地文件: [A8 PDF](01_Automatica_2026/A8_B_online_convex_optimization_constrained_nonlinear_control.pdf)
- 一句话: 把 OCO 和 reference governor 组合，处理非线性系统在未知时变代价下的状态/输入约束控制。
- 问题设定: cost functions time-varying and a priori unknown，系统非线性，需始终满足状态和输入约束。
- 方法核心: OCO 算法追踪时变最优 steady-state reference；reference governor 覆写不可行参考，保证约束满足。
- 理论保证: dynamic regret 由 OCO 算法的 regret 和 path length 线性界定；对 Q-linear convergent OCO 可达到与 cost variation 线性相关的最优量级。
- 关键假设: 需要稳定 feedback、steady-state mapping、闭环 Lipschitz/指数稳定；原文假设模型精确且无不确定性。
- 对 USV/ASV 怎么用: 更适合上层任务分配、能耗优化、编队参考点在线调整，不适合作为底层鲁棒控制主证明。
- 可缝点: 与 `T8` 做分布式在线优化；与 `A4/A7` 做 safety governor。
- 风险点: 原文没有不确定性和攻击；若用于海洋机器人，只能作为任务层优化模块。

### A9 - SafEDMD: A Koopman-based data-driven controller design framework for nonlinear dynamical systems

- 来源: Automatica 185 (2026), Article 112732. DOI: `10.1016/j.automatica.2025.112732`
- 本地文件: [A9 PDF](01_Automatica_2026/A9_B_SafEDMD_Koopman_data_driven_control.pdf)
- 一句话: 用 EDMD 学习 Koopman surrogate，并推导适合控制任务的 proportional error bounds，从而通过 SDP 设计稳定控制器。
- 问题设定: 未知非线性系统的数据驱动控制，传统 EDMD 缺少能用于闭环稳定证明的误差界。
- 方法核心: 用数据学习 bilinear Koopman representation；关键是误差界在原点消失，适合 Lyapunov/robust control；再用 SDP 做反馈设计。
- 理论保证: Theorem 3.1 给出 finite data 下的 proportional learning error bound；后续 controller design 可保证真实非线性系统闭环稳定。
- 关键假设: i.i.d. 数据、采样率、dictionary/observable 选择、局部 Lipschitz 等条件；实验中也讨论 noisy data 的潜力。
- 对 USV/ASV 怎么用: 可作为 USV 非线性动力学数据驱动建模工具，把 USV lifting 到 Koopman 空间后接 MPC/CBF。
- 可缝点: 与 `A6/A7` 组成“Koopman data-driven MPC/CBF”；用来解决“USV 模型不准但有历史航行数据”的问题。
- 风险点: dictionary 选择和误差界验证难；如果论文主线是鲁棒编队，Koopman 可能显得过重。

### T1 - Periodic Event-Triggered Quantized Control for Nonlinear Systems With Packet Losses and Large Transmission Delays

- 来源: IEEE TAC 71(6), 2026. DOI: `10.1109/TAC.2026.3653601`
- 本地文件: [T1 PDF](02_IEEE_TAC_2026/T1_S_PETQC_nonlinear_NCS_packet_loss_delay_quantization.pdf)
- 一句话: 一篇通信约束大合集: nonlinear NCS, periodic event-triggered control, dynamic quantization, packet losses, large transmission delays, asynchronous channels。
- 问题设定: plant-controller 多通信通道，连续信号采样后动态量化，通道异步，可能丢包、大时延、乱序包，且无 ACK。
- 方法核心: 引入 auxiliary variables 和 jump rules 跟踪 total network-induced errors；设计 ETM 和 DQ 条件；提出 encoding rule 和 decoding algorithm 用有限 bits 检测乱序包。
- 理论保证: Theorem 1/2 给出闭环系统对扰动的 ISS；PETQC 在复杂网络因素下保持稳定。
- 关键假设: 每个通道连续丢包数和传输延迟有上界；量化器满足 range/error 条件；存在 ISS Lyapunov function 和采样周期条件。
- 对 USV/ASV 怎么用: 这是通信受限 USV 编队最值得缝的理论核心。可把艇间通信和岸基/leader 通信建成多通道 NCS，加入动态量化、丢包和大时延。
- 可缝点: 与 `A3` 做抗 DoS 无碰撞编队；与 `T6` 做事件触发估计；与 `A2/T2` 做底层非线性鲁棒控制。
- 风险点: 原文是通用 NCS，不是 MAS formation；若直接套，需要重构多艇误差系统并证明网络误差满足它的 ISS 条件。

### T2 - Event-Triggered Dynamic Gains-Based Control of Nonlinear Systems

- 来源: IEEE TAC 71(6), 2026. DOI: `10.1109/TAC.2026.3653246`
- 本地文件: [T2 PDF](02_IEEE_TAC_2026/T2_S_event_triggered_dynamic_gains_nonlinear_control.pdf)
- 一句话: 用事件触发动态增益替代常值大增益，在外部扰动和执行器故障下把状态推进预设邻域，同时避免一直用过大增益。
- 问题设定: 非线性系统受未知外部扰动影响，常值反馈增益需要预先知道扰动大小，过大增益会导致控制输入过激。
- 方法核心: 设计 event-triggered mechanism，当状态变化超过阈值时触发动态增益增长；增长区间有限次；再嵌入 fault-tolerant control。
- 理论保证: Theorem 3.1 给出任意预设邻域内有限时间收敛且动态增益有界；Theorem 3.2 扩展到执行器故障与外扰。
- 关键假设: 存在 ISS Lyapunov function；执行器效率下界和故障偏置有界；系统非线性满足增长约束。
- 对 USV/ASV 怎么用: 适合底层跟踪控制中用动态增益抵抗未知海流、风浪扰动、推进器效率损失。
- 可缝点: 和 `A2` 都是容错鲁棒底层控制，区别是 T2 解决“不要一开始就大增益”的问题。
- 风险点: 动态增益会影响输入饱和和能耗；如果 USV 推进器有限，需要额外处理 saturation。

### T3 - Robust Safety-Critical Control of Uncertain Nonlinear Systems With DoS Attacks

- 来源: IEEE TAC 71(2), 2026. DOI: `10.1109/TAC.2025.3598835`
- 本地文件: [T3 PDF](02_IEEE_TAC_2026/T3_A_robust_safety_critical_control_uncertain_nonlinear_DoS.pdf)
- 一句话: 针对不确定二阶非线性系统，在 sensor-controller 和 controller-actuator 两侧都有 DoS 攻击时，设计 sampled-data safety-critical control。
- 问题设定: 安全约束由一般非线性函数给出，系统有参数不确定，通信两端遭受随机 DoS。
- 方法核心: 提出 governor function，作为广义 barrier function；结合 time- and event-triggered sampling 检测 DoS，并用最新可接收采样信息更新控制律。
- 理论保证: Theorem 4.1 保证安全约束、闭环稳定、无 Zeno；Corollary 4.1/4.2 分别覆盖纯 safety-critical control 和 DoS security control。
- 关键假设: DoS 持续时间和频率满足平均约束；设计参数需按 Algorithm 1 选取，可能保守；高增益技术较明显。
- 对 USV/ASV 怎么用: 可作为“通信攻击下仍保证避碰/安全航行”的理论来源，特别适合把 USV 安全距离、障碍物约束写成 nonlinear safety constraint。
- 可缝点: 与 `A4` 的分布式 CBF 对照；与 `A3/T5/T6` 组成抗 DoS 安全编队。
- 风险点: 单系统二阶非线性，不是 MAS；若用于多艇，需要把安全约束扩展到 pairwise constraints 和分布式信息结构。

### T4 - Resilient Global Practical Fixed-Time Cooperative Output Regulation of Uncertain Nonlinear MASs Subject to DoS Attacks

- 来源: IEEE TAC 71(2), 2026；本地同时保留 arXiv 版本 `2509.08324v1`。
- 本地文件: [T4 arXiv PDF](02_IEEE_TAC_2026/T4_A_fixed_time_COR_uncertain_nonlinear_MAS_DoS.pdf); [T4 IEEE 正式版](02_IEEE_TAC_2026/T4_official_2026_TAC_fixed_time_COR_uncertain_nonlinear_MAS_DoS.pdf)
- 一句话: 不确定非线性 MAS 在 DoS 下，通过分布式 resilient fixed-time observer 和 adaptive fixed-time controller，实现 practical fixed-time COR。
- 问题设定: uncertain nonlinear MAS 需要跟踪 exosystem，同时通信受 DoS 攻击。
- 方法核心: 设计带一串 nonlinear filters 的 fixed-time observer；结合 adaptive backstepping 设计 distributed fixed-time controller。
- 理论保证: 所有闭环信号全局有界；regulated outputs 在固定时间进入可调 residual set；收敛时间上界显式给出。
- 关键假设: DoS duration 有界；node 0 全局可达；exosystem 矩阵特征值半单且实部为零；本文通信图为无向。
- 对 USV/ASV 怎么用: 适合写“固定时间 USV/UUV 协同控制 + DoS 攻击 + 非线性不确定动力学”。
- 可缝点: 与 `A5` 比较可强调 T4 处理 uncertain nonlinear MAS，而 A5 处理 heterogeneous linear MAS 与 directed detail-balanced graph。
- 风险点: practical fixed-time 是进入 residual set，不是精确零；无向图假设可能弱于实际海上网络。

### T5 - HMM-Based Secure Control of Multiagent Systems Under DoS Attacks

- 来源: IEEE TAC 71(2), 2026. DOI: `10.1109/TAC.2025.3602835`
- 本地文件: [T5 PDF](02_IEEE_TAC_2026/T5_B_HMM_secure_control_MAS_DoS.pdf)
- 一句话: 把 DoS 攻击分为 successful/failed 两类，并用 safe mode 主动缓解 successful DoS；HMM 处理真实攻击模式与检测模式之间的异步错配。
- 问题设定: leader-follower MAS 共识，随机 DoS 攻击导致不同通信拓扑；检测算法可能误判。
- 方法核心: ADASC strategy with safe mode；successful DoS 触发 safe mode；hidden Markov model 描述 actual DoS modes 与 estimated attack types 的错配。
- 理论保证: Lyapunov 方法给出 mean-square consensus 的充分条件；LMI 形式便于 MATLAB 求解。
- 关键假设: 无攻击时 leader-follower graph 连通，follower 子图满足连通性；safe mode 的 open-loop divergence rate 低于 normal mode。
- 对 USV/ASV 怎么用: 可把 USV 编队通信攻击检测做成“正常模式/安全模式”切换，并考虑检测误差。
- 可缝点: 与 `A3/T3` 结合，形成“DoS 检测不完美情况下的安全编队控制”。
- 风险点: 原文主要是 leader-follower consensus，不含避碰和欠驱动动力学；safe mode 的物理含义在 USV 中需要设计清楚，例如降速、保持航向、进入安全航迹。

### T6 - Event-Triggered Distributed Hierarchical Secure Estimation Under DoS Attacks

- 来源: IEEE TAC 71(2), 2026. DOI: `10.1109/TAC.2025.3598679`
- 本地文件: [T6 PDF](02_IEEE_TAC_2026/T6_B_event_triggered_hierarchical_secure_estimation_DoS.pdf)
- 一句话: 在无线 cluster networks 中，设计事件触发的层级分布式安全估计；论文还用真实 USV tracking system 实验验证。
- 问题设定: 两层网络，第一层 local wireless sensor networks，第二层 wireless cluster-head networks；CH 网络受 DoS 攻击，局部传感通信需省资源。
- 方法核心: 每个 cluster head 内设计 recursive event-triggered sequential local estimators；再通过 CI fusion 和加权邻接矩阵形成 distributed hierarchical estimator。
- 理论保证: 分布式估计 covariance 一致有界；在 collectively observable 条件下估计收敛；DoS 必须足够 sparse。
- 关键假设: wireless CH networks collectively observable；DoS attack frequency/duration 受约束；传感器触发矩阵有下界。
- 对 USV/ASV 怎么用: 这是最适合加到 USV 编队里的“分布式状态估计/目标跟踪层”。真实 USV tracking experiment 是亮点，可增强工程可信度。
- 可缝点: 与 `T1` 共同构成通信受限估计与控制；与 `A3/A4/T3` 共同构成“估计 - 安全 - 控制”三层框架。
- 风险点: 原文是估计，不是控制；如果作为论文主线，需要说明估计误差如何进入控制稳定性证明。

### T8 - Communication-Efficient Distributed Online Nonconvex Optimization With Time-Varying Constraints

- 来源: 本地 arXiv 版本含 DOI: `10.1109/TAC.2025.3547606`
- 本地文件: [T8 PDF](02_IEEE_TAC_2026/T8_B_distributed_online_nonconvex_optimization_time_varying_constraints.pdf)
- 一句话: 时间变化约束下的分布式在线非凸优化，使用压缩通信和 bandit feedback，给出 network regret 和 constraint violation 的次线性界。
- 问题设定: local loss 非凸、local constraints 凸，二者都随时间任意变化；通信图为 time-varying directed graph；通信资源有限。
- 方法核心: 两个 distributed bandit online primal-dual algorithms，分别处理 one-point 和 two-point bandit feedback；用 bounded absolute compression error 的 compressor。
- 理论保证: one-point 和 two-point 分别有 sublinear network regret 与 cumulative constraint violation bound；Slater condition 下约束违反界进一步降低。
- 关键假设: 决策集有界；梯度有界且 Lipschitz；time-varying directed graph 满足联合强连通；compressor 误差有界。
- 对 USV/ASV 怎么用: 适合上层任务分配、能耗优化、航迹/队形在线调整，不建议作为底层动力学控制主线。
- 可缝点: 与 `A8` 的 OCO-RG 结合，可写“通信高效的分布式在线优化协调层”；与 `T1` 的量化/压缩通信形成通信效率主题。
- 风险点: 优化问题与动力学控制之间还有一层接口；若没有 control Lyapunov/CBF 连接，会像任务规划论文而不是控制论文。

## 4. 主题综合矩阵

| 主题 | 强相关论文 | 可形成的论文模块 |
|---|---|---|
| 欠驱动/海洋机器人动力学 | A2, 缺失 A1 | USV/ASV 轨迹跟踪、容错、外扰抑制 |
| 编队控制 | A3, A4, A5, T4, T5 | leader-follower, COR, fixed-time, collision-free formation |
| DoS/网络攻击 | A3, A5, T3, T4, T5, T6 | attack model, resilient observer, safe mode, sampled-data security |
| 事件触发 | A3, T1, T2, T6 | 事件触发通信、事件触发估计、动态增益触发 |
| 量化/丢包/时延 | T1 | dynamic quantizer, packet loss, large delay, no ACK |
| 安全/避碰/CBF | A4, A7, T3 | CBF, PCBF, governor function, forward invariance |
| 容错/扰动/鲁棒 | A2, T2, A6 | actuator fault, external disturbance, ISS/GUUB, min-max robust MPC |
| 数据驱动 | A6, A9 | UIO, Koopman/SafEDMD, data-driven MPC |
| 在线优化/任务分配 | A8, T8 | OCO, reference governor, compressed distributed optimization |

## 5. 可以直接缝的研究题目

### 题目 1: 通信约束下抗 DoS 的欠驱动 USV 安全编队控制

核心拼法:

- 底层动力学: A2/T2
- 抗 DoS 编队: A3
- CBF 避碰: A4/T3
- 量化丢包大时延: T1
- 状态估计: T6

可能创新句:

“Different from existing resilient formation control works that mainly consider DoS attacks or collision avoidance separately, this work develops an event-triggered quantized safety-critical formation framework for underactuated USVs subject to packet losses, large transmission delays, and actuator faults.”

最需要证明的东西:

- 闭环误差系统在通信网络误差下 ISS 或 GUUB。
- CBF 安全集 forward invariant。
- 触发机制无 Zeno。
- 量化器 zoom-in/zoom-out 后误差仍有界。
- DoS 攻击频率/持续时间约束下观测器收敛。

### 题目 2: 不完美 DoS 检测下 USV 编队的安全模式切换控制

核心拼法:

- HMM 攻击模式识别: T5
- 安全约束/避碰: A4/T3
- 异步 resilient formation: A3
- 底层动态增益或自适应容错: T2/A2

可能创新句:

“A safe-mode switching mechanism is embedded into a resilient USV formation controller to handle mismatch between actual and detected DoS modes, while preserving inter-vessel safety constraints.”

最适合场景:

- DoS 检测器误判。
- 检测到攻击后 USV 降速、保持安全间距、切换到 conservative formation。
- 攻击消失后恢复 normal mode。

### 题目 3: 数据驱动预测 CBF 用于不确定 USV 编队避碰

核心拼法:

- Koopman 数据驱动建模: A9
- UIO + data-driven min-max MPC: A6
- predictive CBF: A7
- 上层在线优化: A8/T8

可能创新句:

“A Koopman-based data-driven min-max MPC with predictive control barrier functions is developed for safe constrained USV formation control under unknown disturbances.”

最需要小心:

- 数据驱动模型误差如何进入 CBF/MPC 安全证明。
- Koopman/EDMD 的字典选择不能只做仿真调参，需要理论或经验依据。
- 多艇分布式版本比单艇 MPC 复杂很多，建议先从 leader-follower 或 small fleet 做起。

## 6. 写论文时最容易被审稿人抓的问题

1. “缝得太多但没有一个深点。”
   - 解决: 主线选一个核心挑战，例如量化 + 丢包 + DoS 下的安全编队，不要同时塞 Koopman、MPC、HMM、固定时间、容错全部。

2. “通用 MAS 没有真正落到 USV/ASV。”
   - 解决: 写清 3-DOF USV kinematics/dynamics、欠驱动约束、海流/风浪扰动、推进器饱和或效率损失。

3. “CBF 安全层和 backstepping/自适应底层不相容。”
   - 解决: 明确安全控制输入作用在哪一层，是速度指令、virtual control 还是实际 thrust/torque；证明底层 tracking error 不破坏安全约束。

4. “事件触发只省通信，没有说明无 Zeno 或最小触发间隔。”
   - 解决: 参考 T1/T3/T6 的触发条件和证明结构，给出 inter-event time 或周期触发采样下的避免 Zeno 逻辑。

5. “DoS 假设太理想。”
   - 解决: 用 average duration/frequency 约束，并讨论攻击能量有限；如果用 HMM，则说明检测误差和模式切换概率。

6. “数据驱动方法安全保证不足。”
   - 解决: 若用 A6/A9/A7，需要把模型误差、估计误差和约束 tightening 明确写进稳定性/安全性证明。

## 7. 最终建议的主框架

如果目标是最快形成一篇高相关控制论文，建议这样收敛:

标题方向:

“Event-triggered quantized safety-critical formation control for underactuated USVs under DoS attacks, packet losses, and actuator faults”

结构:

1. USV 欠驱动动力学与编队误差建模。
2. DoS + 丢包 + 大时延 + 动态量化通信模型。
3. 分布式 resilient observer 或 hierarchical estimator。
4. CBF/safety-critical 避碰约束。
5. 鲁棒自适应/动态增益底层控制器。
6. 稳定性、安全性、无 Zeno/ISS/GUUB 证明。
7. 多艇仿真: 队形保持、避碰、攻击、丢包、时延、推进器故障、外扰对比。

最重要参考:

- A3 负责“抗 DoS + 无碰撞编队”的骨架。
- A4/T3 负责“安全约束证明”的骨架。
- T1 负责“量化 + 丢包 + 大时延”的通信约束。
- A2/T2 负责“故障容错 + 外扰鲁棒”的底层控制。
- T6 负责“事件触发分布式估计”和 USV 应用证据。

## 8. 缺失项补下载后优先补读

### A1 - Hierarchical optimal event-triggered framework for robust formation control of underactuated ASVs

这是清单中最关键但本地缺失的论文。它本身就是 underactuated ASV formation control，应该作为真正的主框架。如果补到 PDF，应优先检查:

- ASV 欠驱动模型和编队误差定义。
- coordination layer 与 control layer 分层结构。
- event-triggered mechanism 是否两层都有。
- optimal control 的 cost function 和 Hamilton-Jacobi-Bellman/critic 近似方式。
- 外部扰动如何进入鲁棒稳定性证明。
- 是否已经考虑输入饱和、丢包、时延、量化、DoS、容错。如果没有，这些就是你的扩展点。

### T7 - LMI-Based Nonlinear Control via Implicit Lyapunov Function for Finite-Time Stabilization

这篇更像理论工具。补到 PDF 后重点看:

- implicit Lyapunov function 的形式。
- LMI 条件如何处理非线性系统有限时间稳定。
- 是否能作为 USV 子系统或误差系统的 finite-time convergence 证明工具。
