---
title: "补充论文索引: USV/ASV + 事件触发 + 量化 + 编队/跟踪"
date: 2026-07-02
scope: "从附件清单中优先补 A/B 组最贴题目的论文"
status:
  downloaded_fulltext_pdfs: 8
  metadata_verified_no_fulltext: 13
  method: "Crossref/DOI/出版社页/开放 PDF 页面核验；只保存可正规访问 PDF；用户补入的正式 PDF 已按 DOI 归档。"
---

# 补充论文索引

这次先补最贴你题目的两组:

- A 组: USV/ASV + 事件触发 + 输入/状态量化 + 编队/跟踪。
- B 组: USV/ASV + 事件触发 + 编队控制，非量化但适合做主线背景。

没有使用非正规下载源。IEEE/Elsevier/Springer 等需要权限的全文，若命令行无法取得，只记录 DOI 和下载状态；开放访问、作者公开版本，以及你后续补入的正式 PDF 已保存到本地。

## 1. 新增文件夹

- `03_USV_ASV_quantization_event_triggered/`
- `04_USV_ASV_event_triggered_formation/`

## 2. 已成功补充全文 PDF

| ID | 论文 | 年份/期刊 | DOI/来源 | 本地文件 | 与题目的关系 |
|---|---|---|---|---|---|
| Q1 | Event-Triggered-Based Distributed Formation Cooperative Tracking Control of Under-Actuated Unmanned Surface Vehicles With Input and State Quantization | 2025, IEEE Transactions on Intelligent Transportation Systems | `10.1109/TITS.2024.3524442` | [PDF](03_USV_ASV_quantization_event_triggered/Q1_2025_IEEE_TITS_USV_formation_tracking_input_state_quantization_event_triggered.pdf) | 最贴题目的主文献之一: 欠驱动 USV 编队跟踪 + input/state quantization + time-varying threshold ETM + distributed ESO。 |
| Q3 | Neuro-adaptive distributed formation tracking control of under-actuated unmanned surface vehicles with input quantization | 2022, Ocean Engineering | `10.1016/j.oceaneng.2022.112492` | [PDF](03_USV_ASV_quantization_event_triggered/Q3_2022_OceanEng_USV_formation_tracking_input_quantization_neuro_adaptive.pdf) | 早期 input quantization + 分布式编队 + two-level guidance/control + RBFNN，适合做 Ning/Li/Chen 量化编队路线的起点。 |
| Q6 | Distributed Formation Maneuvering Quantized Control of Under-Actuated Unmanned Surface Vehicles with Collision and Velocity Constraints | 2024, Journal of Marine Science and Engineering | `10.3390/jmse12050848` | [PDF](03_USV_ASV_quantization_event_triggered/Q6_2024_JMSE_USV_formation_maneuvering_quantized_control.pdf) | 量化控制 + USV 编队机动 + 避碰/速度约束，直接补“量化编队”背景。 |
| Q7 | Trajectory Tracking Control for Underactuated USV with Prescribed Performance and Input Quantization | 2021, Symmetry | `10.3390/sym13112208` | [PDF](03_USV_ASV_quantization_event_triggered/Q7_2021_Symmetry_USV_tracking_prescribed_performance_input_quantization.pdf) | 输入量化 + PPC + 欠驱动 USV 跟踪，可作为早期单艇量化跟踪支撑。 |
| Q10 | Fuzzy Course Tracking Control of Unmanned Surface Vehicle with Actuator Input Quantization and Event-Triggered Mechanism | 2025, Actuators | `10.3390/act14030130` | [PDF](03_USV_ASV_quantization_event_triggered/Q10_2025_Actuators_USV_course_actuator_input_quantization_event_triggered.pdf) | 航向控制 + 执行器输入量化 + ETM，适合底层 course/yaw 控制相关工作。 |
| Q-extra | Adaptive Sliding Mode Control for Unmanned Surface Vehicle Trajectory Tracking Based on Event-Driven and Control Input Quantization | 2025, Actuators | `10.3390/act14090457` | [PDF](03_USV_ASV_quantization_event_triggered/Q_extra_2025_Actuators_USV_trajectory_event_driven_control_input_quantization.pdf) | 附加开放论文，题目也贴“event-driven + input quantization + USV trajectory tracking”。 |
| Q-extra | Velocity-transformation-based adaptive nonlinear extended state observer strategy for quantized posture-feedback tracking of underactuated surface vehicles with velocity constraints | 2026, ISA Transactions | `10.1016/j.isatra.2025.12.037` | [PDF](03_USV_ASV_quantization_event_triggered/Q_extra_2026_ISA_USV_quantized_posture_feedback_ANESO_velocity_constraints.pdf) | 姿态量化反馈 + ANESO + 速度约束 + 输入饱和，适合扩展“量化输出反馈/无速度测量/约束控制”支线。 |
| B3 | Fixed-time leader-follower formation control of underactuated unmanned surface vehicles with unknown dynamics and ocean disturbances | 2023, European Journal of Control | `10.1016/j.ejcon.2023.100784`; 作者公开 accepted version | [PDF](04_USV_ASV_event_triggered_formation/B3_2023_EJC_USV_fixed_time_leader_follower_unknown_dynamics_ocean_disturbances.pdf) | 固定时间 + 欠驱动 USV 编队 + 未知动力学/海洋扰动，适合给底层鲁棒固定时间编队做支撑。 |

## 3. 已核验但暂未保存全文的核心论文

这些条目的 DOI/出版社信息已核验。暂未保存原因通常是 IEEE/Elsevier/Springer 正文需要权限，或命令行拿到的是登录/跳转页。建议你后续用学校网络、IEEE Xplore、ScienceDirect 或浏览器登录后下载。

| ID | 优先级 | 论文 | 年份/期刊 | DOI | 状态 | 怎么用 |
|---|---|---|---|---|---|---|
| Q2 | 必读 | Distributed extended state observer based formation tracking control of under-actuated unmanned surface vehicles with input and state quantization | 2024, Ocean Engineering | `10.1016/j.oceaneng.2024.118872` | ScienceDirect 权限型，未保存 | 分布式 ESO + 输入/状态量化 + USV 编队跟踪，适合“估计器 + 量化通信”模块。 |
| Q4 | 必读 | Event-Triggered Based Trajectory Tracking Control of Under-Actuated Unmanned Surface Vehicle With State and Input Quantization | 2024, IEEE T-IV | `10.1109/TIV.2023.3339852` | 官方 IEEE PDF 返回登录/权限页，未保存 | 单艇跟踪 + 状态/输入量化 + ETM，可作为多艇编队前置。 |
| Q5 | 必读 | Quantized-communication-based neural network control for formation tracking of networked multiple unmanned surface vehicles without velocity information | 2022, Engineering Applications of Artificial Intelligence | `10.1016/j.engappai.2022.105160` | Elsevier 权限型，未保存 | 量化通信 + 多 USV 编队 + 无速度测量，适合“无速度/输出反馈”支线。 |
| Q8 | 强相关 | Robust trajectory tracking with adjustable performance of underactuated surface vessels via quantized state feedback | 2022, Ocean Engineering | `10.1016/j.oceaneng.2021.110475` | ScienceDirect 权限型，未保存 | 状态反馈量化 + 鲁棒轨迹跟踪。 |
| Q9 | 强相关 | Fuzzy course tracking control of an unmanned surface vehicle with event-triggered mechanism and input quantization | 2023, Ocean Engineering | `10.1016/j.oceaneng.2023.115704` | ScienceDirect 权限型，未保存 | fuzzy adaptive + course tracking + ETM + input quantization。 |
| Q11 | 强相关 | Disturbance observer based adaptive trajectory tracking control for Unmanned Surface Vehicle with input and state quantization | 2024, Ocean Engineering | `10.1016/j.oceaneng.2024.118206` | ScienceDirect 权限型，未保存 | DOB + 输入/状态量化 + 跟踪，适合海流/风浪扰动观测器段落。 |
| Q12 | 强相关 | Event-triggered anti-disturbance trajectory tracking for under-actuated surface vehicle under multiple constraints and input quantization | 2025, Ocean Engineering | `10.1016/j.oceaneng.2025.121111` | ScienceDirect 权限型，未保存 | 抗扰 + 多约束 + 输入量化 + ETM，特别适合写“更强约束但仍缺少网络丢包/大时延”。 |
| Q13 | 强相关 | Event-triggered adaptive heading control for unmanned surface vehicles with input quantification and disturbance observer | 2025, Ocean Engineering | `10.1016/j.oceaneng.2025.122657` | ScienceDirect 权限型，未保存 | heading/yaw 控制 + DOB + ETM + input quantization。 |
| Q14 | 强相关 | Efficient anti-disturbance with collision-obstacle avoidance for under-actuated ships under signal quantization | 2026, Ocean Engineering | `10.1016/j.oceaneng.2025.123123` | ScienceDirect 权限型，未保存 | 信号量化 + 抗扰 + 避碰/避障，是你后续加 CBF/安全约束时的重要近作。 |
| B1 | 必读 | Distributed Event-Triggered Formation Control of USVs with Prescribed Performance | 2022, Journal of Systems Science and Complexity | `10.1007/s11424-021-0150-0` | Springer PDF 返回跳转页，未保存 | USV event-triggered formation + PPC + 碰撞避免 + 连通性保持，属于主线背景。 |
| B2 | 必读 | Robust practical fixed-time leader-follower formation control for underactuated autonomous surface vessels using event-triggered mechanism | 2021, Ocean Engineering | `10.1016/j.oceaneng.2021.109026` | ScienceDirect 权限型，未保存 | fixed-time/practical fixed-time + ETM + ASV 编队。 |
| B5 | 强相关 | Adaptive fuzzy finite-time event-triggered formation control for unmanned surface vehicle systems | 2024, Ocean Engineering | `10.1016/j.oceaneng.2023.116567` | ScienceDirect 权限型，未保存 | fuzzy adaptive + finite-time + ETM + USV formation。 |
| B6 | 强相关 | Event-triggered cooperative path following control of multiple underactuated unmanned surface vehicles with complex unknowns and actuator saturation | 2022, Ocean Engineering | `10.1016/j.oceaneng.2022.110740` | ScienceDirect 权限型，未保存 | 协同路径跟随 + UDE/HGO + 执行器饱和 + ETM。 |
| B7 | 强相关 | Distributed dynamic edge-based event-triggered formation control for multiple underactuated unmanned surface vessels | 2022, Ocean Engineering | `10.1016/j.oceaneng.2022.112319` | ScienceDirect 权限型，未保存 | dynamic edge-based ETM，适合你的事件触发机制对比。 |
| B8 | 强相关 | Distributed observer position-based event-triggered formation control for unmanned surface vessels with confined inter-event times | 2024, Ocean Engineering | `10.1016/j.oceaneng.2024.116884` | ScienceDirect 权限型，未保存 | 分布式观测器 + position-based ETM + confined inter-event times，适合 Zeno-free/MIET。 |

## 4. 这批补充文献怎么和已有 TAC/Automatica 主线拼

最强组合现在可以写成:

`T1 (PETQC: 量化/丢包/大时延)` + `Q1/Q2/Q3/Q4 (USV 输入/状态量化与事件触发)` + `A3/A4/T3 (抗 DoS + 安全/避碰)` + `A2/T2/Q11-Q14 (DOB/ESO/动态增益/容错抗扰)`

其中:

- `Q1/Q2/Q3/Q4` 负责证明“USV 领域确实已经有人做 input/state quantization + event-triggered”，但多集中在量化与触发本身。
- `T1` 负责把问题升级到“packet losses + large delays + no ACK + dynamic quantizer”的网络化控制强约束。
- `A3/A4/T3` 负责避碰、安全和 DoS 攻击下的理论骨架。
- `Q6/Q10/Q12/Q14` 负责补充海洋场景中的约束、避障、航向控制和抗扰动细节。

## 5. 后续优先下载顺序

如果你准备继续补全文，建议优先级如下:

1. Q2 `10.1016/j.oceaneng.2024.118872`
2. Q4 `10.1109/TIV.2023.3339852`
3. Q11 `10.1016/j.oceaneng.2024.118206`
4. Q12 `10.1016/j.oceaneng.2025.121111`
5. Q14 `10.1016/j.oceaneng.2025.123123`
6. B1 `10.1007/s11424-021-0150-0`
7. B8 `10.1016/j.oceaneng.2024.116884`

这些拿到之后，USV/ASV + 事件触发 + 量化 + 编队/跟踪这条线会更完整。

## 6. 核验来源

主要核验入口:

- IEEE Xplore: `https://ieeexplore.ieee.org/document/10897301/`
- IEEE Xplore: `https://ieeexplore.ieee.org/document/10345723/`
- MDPI JMSE: `https://www.mdpi.com/2077-1312/12/5/848`
- MDPI Symmetry DOI: `https://doi.org/10.3390/sym13112208`
- MDPI Actuators DOI: `https://doi.org/10.3390/act14030130`
- Springer JSSC: `https://link.springer.com/article/10.1007/s11424-021-0150-0`
- EJC author PDF: `https://web.tecnico.ulisboa.pt/~pedro.batista/GOA/IJ/GOA-IJ-66.pdf`
- Crossref DOI API and DOI resolver for the DOI checks above.
