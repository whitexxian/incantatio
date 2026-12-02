# 水轮厅样段 · 断点（2026-12-02）

当前没有替换正式学院入口。新入口 `run_waterhall_study.bat` / `academy/waterhall_slice.tscn` 已实机运行。测试窗口使用 Hidden。

已落盘：
- waterhall_world.gd 单一规则空间（world agent 正修双向楼梯与 w3 原解法失败项）；临时测试首轮 23/25，不能宣称通过。
- Root slice/view/interface/course/runtime_check：一名真实原版猫、成熟研究/四槽/设置/空手、55°size11.2跟随、真实GLB、上层地面鼠标拾取、桥的实际pivot、样段独立保存。正式入口/存档不替换。
- runtime/ 下六张 GPU 实机图，首轮视觉不通过：灰墙、弱设备焦点、空地、上廊遮挡、尾水未有实际水。
- V2 静态 GLB 10点复核通过。V3 builder 正清理 flag/slab 共面 Z-fighting、复用现有PBR贴图、分离S2南挡墙的遮挡组。
- 统一施法距离只在样段试验420px=5.25m，现有 target/anchor 共用 Magic.plan。发现 crea 早返回漏距：scripts/magic/magic.gd 新增 uniform_cast_range opt-in 检查；旧关卡无此flag行为不变。原件备份 versions/baselines/waterhall-range-20261202/magic.gd（SHA256 3522E7EC3863EFC4B1EDD41AD527C903B24B38C1BA69A001F69A9CEE175E5A99）。World agent负责给Study置flag并补近远真实施法测试。
- 集成冒烟7项已通过（范围配置、相机、空手、overlay、回入口），日志integration-test.log。退出偶发4 ObjectDB/2resource提示尚未定位；verbose一轮没有复现。启动系统证书错误仍保留。

待继续：
1. World agent 完成真实S2上下走、轮箱变轮入座、永久断动力三次实投、尾水静水+床深一致性、样段施法距离近远测试。
2. Builder V3导出后重新import并取同机位GPU图。不要拿旧V2图说明V3通过。
3. Reviewer复查S2南挡墙、廊下、正常角色比例/焦点。现有图片均不作商业视觉通过。
4. 处理保存恢复event标签（Root已加object_tags；还需运行回归），多输入门与供电不能串线。
5. 水面亮蓝条需降低竞争（当前沿用旧Waterworks材质；未改）。Steam信号已接3D粒子但尚未GPU触发检查。
6. 保存最终源文件包与简短汇报；用户要求额度接近上限时停下保存。当前无法读取账户剩余额度，不虚构。

禁止ImageGen/旧AI素材。原Magic唯一改动为样段opt-in范围；Wizard/MagicObject未修改。不要批量扩展至8间直到本样段真实画面/路线成立。
