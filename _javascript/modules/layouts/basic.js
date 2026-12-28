import { back2top } from '../components/back-to-top';
import { loadTooptip } from '../components/tooltip-loader';
import { initGlossaryTerms } from '../components/glossary-terms';

export function basic() {
  back2top();
  loadTooptip();
  initGlossaryTerms();
}
