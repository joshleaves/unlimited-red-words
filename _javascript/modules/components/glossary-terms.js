function initGlossaryTerms() {
  const terms = Array.from(document.querySelectorAll('.glossary-term'));
  if (terms.length === 0) return;

  const close = (except) => {
    terms.forEach((term) => {
      if (term === except) return;
      term.classList.remove('is-open');
      term.blur();
    });
  };

  const positionTip = (term) => {
    const tip = term.querySelector('.glossary-tip');
    if (!tip) return;
    tip.style.setProperty('--glossary-shift', '0px');
    term.classList.remove('is-above');
    // Small screens show the tooltip as a fixed sheet at the bottom.
    if (window.matchMedia('(max-width: 767.98px)').matches) return;
    const rect = tip.getBoundingClientRect();
    if (rect.width === 0) return;
    const margin = 8;
    if (rect.bottom > window.innerHeight - margin) term.classList.add('is-above');
    let shift = 0;
    if (rect.left < margin) shift = margin - rect.left;
    else if (rect.right > window.innerWidth - margin) {
      shift = window.innerWidth - margin - rect.right;
    }
    tip.style.setProperty('--glossary-shift', `${shift}px`);
  };

  const toggle = (term) => {
    const isOpen = term.classList.contains('is-open');
    close(term);
    term.classList.toggle('is-open', !isOpen);
    if (isOpen) term.blur();
    else positionTip(term);
  };

  terms.forEach((term) => {
    term.addEventListener('mouseenter', () => {
      close(term);
      positionTip(term);
    });
    term.addEventListener('focus', () => {
      close(term);
      positionTip(term);
    });
    term.addEventListener('click', (event) => {
      if (event.target instanceof Element && event.target.closest('a')) return;
      toggle(term);
    });
    term.addEventListener('keydown', (event) => {
      if (event.repeat || (event.key !== 'Enter' && event.key !== ' ')) return;
      event.preventDefault();
      toggle(term);
    });
  });

  document.addEventListener('click', (event) => {
    const target = event.target instanceof Element ? event.target : null;
    if (!target || !target.closest('.glossary-term')) close();
  });

  document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') close();
  });
}

export { initGlossaryTerms };
