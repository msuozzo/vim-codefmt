" Copyright 2025 Google Inc. All rights reserved.
"
" Licensed under the Apache License, Version 2.0 (the "License");
" you may not use this file except in compliance with the License.
" You may obtain a copy of the License at
"
"     http://www.apache.org/licenses/LICENSE-2.0
"
" Unless required by applicable law or agreed to in writing, software
" distributed under the License is distributed on an "AS IS" BASIS,
" WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
" See the License for the specific language governing permissions and
" limitations under the License.


let s:plugin = maktaba#plugin#Get('codefmt')

" See https://oxc.rs/docs/guide/usage/formatter.html for supported file types.
let s:supported_filetypes = ['javascript', 'javascriptreact', 'typescript',
      \ 'typescriptreact', 'json', 'jsonc', 'css', 'scss', 'less', 'html',
      \ 'vue', 'markdown', 'mdx', 'yaml', 'graphql', 'toml']


""
" @private
" Formatter: oxfmt
function! codefmt#oxfmt#GetFormatter() abort
  let l:formatter = {
      \ 'name': 'oxfmt',
      \ 'setup_instructions': 'Install oxfmt (https://oxc.rs/) ' .
          \ 'and configure the oxfmt_executable flag'}

  function l:formatter.IsAvailable() abort
    return executable(s:plugin.Flag('oxfmt_executable'))
  endfunction

  function l:formatter.AppliesToBuffer() abort
    return index(s:supported_filetypes, &filetype) >= 0
  endfunction

  ""
  " Reformat the current buffer with oxfmt or the binary named in
  " @flag(oxfmt_executable).
  function l:formatter.Format() abort
    let l:cmd = [s:plugin.Flag('oxfmt_executable')]

    " oxfmt uses --stdin-filepath to infer the parser from the file extension.
    if @% != ""
      call extend(l:cmd, ['--stdin-filepath', expand('%:p')])
    endif

    try
      call codefmt#formatterhelpers#Format(l:cmd)
    catch /ERROR(ShellError):/
      " Parse all the errors and stick them in the quickfix list.
      let l:errors = []
      for l:line in split(v:exception, "\n")
        let l:tokens = matchlist(l:line,
            \ '\C\v^\s*(\d+)\s*\|\s*(.*)')
        if !empty(l:tokens)
          call add(l:errors, {
              \ 'filename': @%,
              \ 'lnum': l:tokens[1],
              \ 'text': l:tokens[2]})
        endif
      endfor

      if empty(l:errors)
        " Couldn't parse oxfmt error format; display it all.
        call maktaba#error#Shout('Error formatting file: %s', v:exception)
      else
        call setqflist(l:errors, 'r')
        cc 1
      endif
    endtry
  endfunction

  return l:formatter
endfunction
