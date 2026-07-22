/**
 * AIMessage UI 交互脚本 v1.0
 * 功能：表单验证、滑动交互、模态框、Toast、开关组件等
 */

// ========== 工具函数 ==========
const $ = (sel, parent = document) => parent.querySelector(sel);
const $$ = (sel, parent = document) => [...parent.querySelectorAll(sel)];
const delay = ms => new Promise(r => setTimeout(r, ms));

// ========== Toast 提示 ==========
const Toast = {
  container: null,
  init() {
    if (!this.container) {
      this.container = document.createElement('div');
      this.container.className = 'toast-wrap';
      document.body.appendChild(this.container);
    }
  },
  show(message, type = 'default', duration = 3000) {
    this.init();
    const toast = document.createElement('div');
    toast.className = `toast ${type}`;
    toast.textContent = message;
    this.container.appendChild(toast);
    setTimeout(() => toast.remove(), duration);
  },
  success(msg) { this.show(msg, 'success'); },
  error(msg) { this.show(msg, 'error'); },
  warning(msg) { this.show(msg, 'warning'); }
};

// ========== 模态框 ==========
const Modal = {
  show(id) {
    const overlay = $(`#${id}`);
    if (overlay) overlay.classList.add('show');
  },
  hide(id) {
    const overlay = $(`#${id}`);
    if (overlay) overlay.classList.remove('show');
  },
  init() {
    $$('.modal-overlay').forEach(overlay => {
      overlay.addEventListener('click', e => {
        if (e.target === overlay) overlay.classList.remove('show');
      });
      const closeBtn = $('.modal-close', overlay);
      if (closeBtn) closeBtn.addEventListener('click', () => overlay.classList.remove('show'));
    });
  }
};

// ========== 底部面板 ==========
const Sheet = {
  show(id) {
    const overlay = $(`#${id}`);
    if (overlay) overlay.classList.add('show');
  },
  hide(id) {
    const overlay = $(`#${id}`);
    if (overlay) overlay.classList.remove('show');
  }
};

// ========== 开关组件 ==========
const Switch = {
  init() {
    $$('.switch').forEach(sw => {
      sw.addEventListener('click', () => {
        sw.classList.toggle('on');
        const event = new CustomEvent('change', { 
          detail: { value: sw.classList.contains('on') }
        });
        sw.dispatchEvent(event);
      });
    });
  }
};

// ========== 滑块组件 ==========
const Slider = {
  init() {
    $$('.slider').forEach(slider => {
      const thumb = $('.slider-thumb', slider) || document.createElement('div');
      const fill = $('.slider-fill', slider) || document.createElement('div');
      
      if (!thumb.parentElement) {
        thumb.className = 'slider-thumb';
        slider.appendChild(thumb);
      }
      if (!fill.parentElement) {
        fill.className = 'slider-fill';
        slider.insertBefore(fill, thumb);
      }
      
      let isDragging = false;
      
      const updateValue = (e) => {
        const rect = slider.getBoundingClientRect();
        let x = (e.touches ? e.touches[0].clientX : e.clientX) - rect.left;
        let percent = Math.max(0, Math.min(100, (x / rect.width) * 100));
        
        fill.style.width = `${percent}%`;
        thumb.style.left = `${percent}%`;
        thumb.style.transform = 'translateY(-50%) translateX(-50%)';
        
        slider.dataset.value = Math.round(percent);
        slider.dispatchEvent(new CustomEvent('input', { detail: { value: Math.round(percent) } }));
      };
      
      slider.addEventListener('mousedown', e => { isDragging = true; updateValue(e); });
      slider.addEventListener('touchstart', e => { isDragging = true; updateValue(e); }, { passive: true });
      
      document.addEventListener('mousemove', e => { if (isDragging) updateValue(e); });
      document.addEventListener('touchmove', e => { if (isDragging) updateValue(e); }, { passive: true });
      
      document.addEventListener('mouseup', () => { isDragging = false; });
      document.addEventListener('touchend', () => { isDragging = false; });
      
      // 初始化
      const initial = slider.dataset.initial || 50;
      fill.style.width = `${initial}%`;
      thumb.style.left = `${initial}%`;
      thumb.style.transform = 'translateY(-50%) translateX(-50%)';
    });
  }
};

// ========== 表单验证 ==========
const FormValidator = {
  rules: {
    required: v => v.trim() !== '' || '此项必填',
    phone: v => /^1[3-9]\d{9}$/.test(v) || '请输入正确的手机号',
    email: v => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v) || '请输入正确的邮箱',
    minLength: (v, len) => v.length >= len || `至少${len}个字符`,
    maxLength: (v, len) => v.length <= len || `最多${len}个字符`,
  },
  
  validate(input) {
    const rules = (input.dataset.rules || '').split(',').filter(Boolean);
    const value = input.value;
    let error = null;
    
    for (const rule of rules) {
      const [name, arg] = rule.split(':');
      if (this.rules[name]) {
        const result = this.rules[name](value, arg);
        if (result !== true) error = result;
      }
    }
    
    const wrap = input.closest('.input-group') || input.parentElement;
    input.classList.remove('input-error', 'input-success');
    $('.error-msg', wrap)?.remove();
    
    if (error) {
      input.classList.add('input-error');
      const msg = document.createElement('span');
      msg.className = 'error-msg t-mini';
      msg.style.cssText = 'color:var(--danger);margin-top:4px;display:block';
      msg.textContent = error;
      wrap.appendChild(msg);
      return false;
    } else if (value) {
      input.classList.add('input-success');
    }
    return true;
  },
  
  init() {
    $$('.input[data-rules]').forEach(input => {
      input.addEventListener('blur', () => this.validate(input));
      input.addEventListener('input', () => {
        input.classList.remove('input-error');
        $('.error-msg', input.parentElement)?.remove();
      });
    });
    
    $$('form').forEach(form => {
      form.addEventListener('submit', e => {
        let valid = true;
        $$('.input[data-rules]', form).forEach(input => {
          if (!this.validate(input)) valid = false;
        });
        if (!valid) e.preventDefault();
      });
    });
  }
};

// ========== 下拉刷新 ==========
const PullToRefresh = {
  init(container, onRefresh) {
    let startY = 0;
    let pulling = false;
    const threshold = 80;
    
    container.addEventListener('touchstart', e => {
      if (container.scrollTop === 0) {
        startY = e.touches[0].pageY;
        pulling = true;
      }
    }, { passive: true });
    
    container.addEventListener('touchmove', e => {
      if (!pulling) return;
      const y = e.touches[0].pageY;
      const diff = y - startY;
      if (diff > 0 && diff < threshold * 1.5) {
        container.style.transform = `translateY(${diff * 0.4}px)`;
      }
    }, { passive: true });
    
    container.addEventListener('touchend', async e => {
      if (!pulling) return;
      pulling = false;
      const transform = container.style.transform;
      const match = transform.match(/translateY\((.+)px\)/);
      const y = match ? parseFloat(match[1]) : 0;
      
      if (y > threshold) {
        container.style.transition = 'transform 0.2s';
        container.style.transform = `translateY(${threshold}px)`;
        await onRefresh();
      }
      container.style.transition = 'transform 0.3s';
      container.style.transform = '';
      setTimeout(() => container.style.transition = '', 300);
    });
  }
};

// ========== 无限滚动 ==========
const InfiniteScroll = {
  init(container, onLoadMore, threshold = 100) {
    container.addEventListener('scroll', async () => {
      const { scrollTop, scrollHeight, clientHeight } = container;
      if (scrollTop + clientHeight >= scrollHeight - threshold) {
        if (!container.dataset.loading) {
          container.dataset.loading = 'true';
          await onLoadMore();
          delete container.dataset.loading;
        }
      }
    });
  }
};

// ========== 滑动手势 ==========
const SwipeGesture = {
  init(element, options = {}) {
    let startX = 0;
    let startY = 0;
    const threshold = options.threshold || 50;
    
    element.addEventListener('touchstart', e => {
      startX = e.touches[0].clientX;
      startY = e.touches[0].clientY;
    }, { passive: true });
    
    element.addEventListener('touchend', e => {
      const endX = e.changedTouches[0].clientX;
      const endY = e.changedTouches[0].clientY;
      const diffX = endX - startX;
      const diffY = endY - startY;
      
      if (Math.abs(diffX) > Math.abs(diffY) && Math.abs(diffX) > threshold) {
        if (diffX > 0) options.onSwipeRight?.();
        else options.onSwipeLeft?.();
      }
    });
  }
};

// ========== 点击涟漪效果 ==========
const Ripple = {
  init() {
    $$('.btn, .tab, .chip, .list-item').forEach(el => {
      el.addEventListener('click', function(e) {
        const rect = this.getBoundingClientRect();
        const x = e.clientX - rect.left;
        const y = e.clientY - rect.top;
        
        const ripple = document.createElement('span');
        ripple.style.cssText = `
          position:absolute; width:100px; height:100px;
          background:rgba(255,255,255,.3); border-radius:50%;
          transform:translate(-50%,-50%) scale(0);
          left:${x}px; top:${y}px; pointer-events:none;
          animation:ripple .6s ease-out;
        `;
        this.style.position = 'relative';
        this.style.overflow = 'hidden';
        this.appendChild(ripple);
        setTimeout(() => ripple.remove(), 600);
      });
    });
  }
};

// 添加涟漪动画
const style = document.createElement('style');
style.textContent = `@keyframes ripple{to{transform:translate(-50%,-50%) scale(2.5);opacity:0}}`;
document.head.appendChild(style);

// ========== 聊天输入框自动高度 ==========
const AutoResizeTextarea = {
  init() {
    $$('textarea.auto-resize').forEach(ta => {
      const resize = () => {
        ta.style.height = 'auto';
        ta.style.height = Math.min(ta.scrollHeight, 120) + 'px';
      };
      ta.addEventListener('input', resize);
      resize();
    });
  }
};

// ========== 消息发送动画 ==========
const MessageAnimator = {
  send(container, messageHtml) {
    const msg = document.createElement('div');
    msg.innerHTML = messageHtml;
    msg.firstElementChild.style.opacity = '0';
    container.appendChild(msg);
    
    requestAnimationFrame(() => {
      msg.firstElementChild.style.opacity = '1';
      container.scrollTop = container.scrollHeight;
    });
  }
};

// ========== 进度条动画 ==========
const Progress = {
  animate(element, to, duration = 500) {
    const from = parseFloat(element.style.width) || 0;
    const start = performance.now();
    
    const tick = (now) => {
      const elapsed = now - start;
      const progress = Math.min(elapsed / duration, 1);
      const value = from + (to - from) * progress;
      element.style.width = `${value}%`;
      if (progress < 1) requestAnimationFrame(tick);
    };
    
    requestAnimationFrame(tick);
  }
};

// ========== 初始化 ==========
document.addEventListener('DOMContentLoaded', () => {
  Modal.init();
  Switch.init();
  Slider.init();
  FormValidator.init();
  Ripple.init();
  AutoResizeTextarea.init();
  
  // 链接点击反馈
  $$('a[href]').forEach(link => {
    link.addEventListener('click', function() {
      this.style.transform = 'scale(0.97)';
      setTimeout(() => this.style.transform = '', 150);
    });
  });
});

// 导出到全局
window.AIMessageUI = {
  Toast,
  Modal,
  Sheet,
  Switch,
  Slider,
  FormValidator,
  PullToRefresh,
  InfiniteScroll,
  SwipeGesture,
  Ripple,
  AutoResizeTextarea,
  MessageAnimator,
  Progress,
  $
};