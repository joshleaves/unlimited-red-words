import { basic, initSidebar, initTopbar } from './modules/layouts';

function initListsFilter() {
  const root = document.getElementById('page-lists');
  if (!root) return;

  const mediaBtns = Array.from(root.querySelectorAll('.lists-media-filter'));
  const statusBtns = Array.from(root.querySelectorAll('.lists-status-filter'));
  const search = document.getElementById('lists-search');
  const items = Array.from(root.querySelectorAll('li.lists-item'));
  const empty = document.getElementById('page-lists-empty');
  const mediaState = {};
  mediaBtns.forEach((b) => {
    mediaState[b.dataset.filter] = true;
  });
  let status = 'all';

  const norm = (value) =>
    value
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '')
      .toLowerCase()
      .trim();

  const apply = () => {
    const query = search ? norm(search.value) : '';
    let visible = 0;
    items.forEach((li) => {
      const mediaOk = mediaState[li.dataset.listCat] !== false;
      const statusOk = status === 'all' || li.dataset.listStatus === status;
      const nameOk = !query || norm(li.dataset.listName || '').includes(query);
      const show = mediaOk && statusOk && nameOk;
      li.classList.toggle('lists-hidden', !show);
      if (show) visible += 1;
    });
    mediaBtns.forEach((b) => {
      b.setAttribute('aria-pressed', String(!!mediaState[b.dataset.filter]));
    });
    statusBtns.forEach((b) => {
      b.setAttribute('aria-pressed', String(b.dataset.status === status));
    });
    if (empty) empty.classList.toggle('d-none', visible > 0);
  };

  mediaBtns.forEach((btn) => {
    btn.addEventListener('click', () => {
      const allOn = mediaBtns.every((b) => mediaState[b.dataset.filter]);
      if (allOn) {
        mediaBtns.forEach((b) => {
          mediaState[b.dataset.filter] = b === btn;
        });
      } else {
        mediaState[btn.dataset.filter] = !mediaState[btn.dataset.filter];
        if (!mediaBtns.some((b) => mediaState[b.dataset.filter])) {
          mediaBtns.forEach((b) => {
            mediaState[b.dataset.filter] = true;
          });
        }
      }
      apply();
    });
  });

  statusBtns.forEach((btn) => {
    btn.addEventListener('click', () => {
      status = btn.dataset.status;
      apply();
    });
  });

  if (search) search.addEventListener('input', apply);
}

initSidebar();
initTopbar();
basic();
initListsFilter();
