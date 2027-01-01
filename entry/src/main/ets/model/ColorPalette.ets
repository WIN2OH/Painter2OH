/** 经典画图三行调色板（第 1/2 行 10 色 + 第 3 行 10 空槽） */
export const PALETTE_ROW1: string[] =
  ['#000000', '#7F7F7F', '#880015', '#ED1C24', '#FF7F27', '#FFF200', '#22B14C', '#00A2E8', '#3F48CC', '#A349A9'];
export const PALETTE_ROW2: string[] =
  ['#FFFFFF', '#C3C3C3', '#B97A57', '#FFAEC9', '#FFC90E', '#EFE4B0', '#B5E61D', '#99D9EA', '#7092BE', '#C8BFE7'];
/** 第 3 行：空槽（点击后成为当前编辑色的自定义色位） */
export const PALETTE_ROW3: string[] =
  ['', '', '', '', '', '', '', '', '', ''];

/** 「编辑颜色」对话框的「基本颜色」48 色（4 行 × 12 列，取自原版 EditColors 对话框 dump） */
export const BASIC_COLORS: string[][] = [
  ['#F08784', '#EB3324', '#774342', '#8E403A', '#3A0603', '#9FFCFD',
    '#73FBFD', '#3282F6', '#0023F5', '#00129A', '#16417C', '#000C7B'],
  ['#FFFE91', '#FFFD55', '#F09B59', '#F08650', '#784315', '#817F26',
    '#7E84F7', '#732BF5', '#3580BB', '#00023D', '#58135E', '#3A083E'],
  ['#A1FB8E', '#A1FA4F', '#75F94D', '#75FA61', '#75FA8D', '#818049',
    '#EF88BE', '#EE8AF8', '#EA3FF7', '#EA3680', '#7F82BB', '#75163F'],
  ['#377D22', '#377E47', '#367E7F', '#507F80', '#183E0C', '#173F3F',
    '#741B7C', '#39107B', '#000000', '#808080', '#C0C0C0', '#FFFFFF']
];

/** 自定义颜色槽位总数（6 列 × 4 行） */
export const CUSTOM_COLOR_SLOTS: number = 24;

/** 自定义颜色网格列数 */
export const CUSTOM_COLOR_COLS: number = 6;
