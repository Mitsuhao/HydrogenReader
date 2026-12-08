/* 阶段 1 自检脚本：不访问网络，不调用尚未实现的 JSBridge。 */
(function () {
  'use strict';

  function setResult(id, text, className) {
    var element = document.getElementById(id);
    element.textContent = text;
    element.className = className;
  }

  // defer 脚本执行到这里，说明 rawfile 的 JS 子资源已加载并运行。
  setResult('js-status', '执行成功', 'pass');
  document.getElementById('page-url').textContent = window.location.href;

  // 只验证临时读写；重要数据将在后续阶段通过 JSBridge 下沉到原生。
  try {
    var storageKey = 'legado_e_stage1_storage_probe';
    var expectedValue = 'available';
    window.localStorage.setItem(storageKey, expectedValue);
    var actualValue = window.localStorage.getItem(storageKey);
    window.localStorage.removeItem(storageKey);

    if (actualValue !== expectedValue) {
      throw new Error('读取结果与写入结果不一致');
    }
    setResult('storage-status', '临时读写通过', 'pass');
  } catch (error) {
    setResult('storage-status', '不可用：' + error.message, 'error');
  }

  var darkModeQuery = window.matchMedia('(prefers-color-scheme: dark)');
  function renderTheme() {
    setResult('theme-status', darkModeQuery.matches ? '深色模式' : '浅色模式', 'pass');
  }

  renderTheme();
  // 系统主题变化时立即更新检测结果；CSS 会通过媒体查询同步切换颜色。
  darkModeQuery.addEventListener('change', renderTheme);
})();
