/*
  this is a patch of
  https://fossil.turtleware.eu/wecl/file?name=Code/wecl.c
  original author: Daniel Kochmański

  What is patched:
  + wecl_cstring_to_string_or_nil(const char *s) function,
    used to resolve the cstring -> UTF8
 */
#include <stdio.h>
#include <emscripten.h>
#include <ecl/ecl.h>

/*
  ref: ecl/src/c/string.d
  cl_object
  ecl_cstring_to_base_string_or_nil(const char *s)
  {
    if (s == NULL)
      return ECL_NIL;
    else
      return ecl_make_simple_base_string(s,-1);
  }
 */
static cl_object wecl_cstring_to_string_or_nil(const char *s) {
  if (s == NULL)
    return ECL_NIL;
  else
    return ecl_decode_from_cstring(cstring, -1, ecl_make_keyword("UTF-8"));
}

/* Easy peasy evals */

EM_JS(char *, js_eval_inner, (const char *cexpr), {
    jsexpr = Module.UTF8ToString(cexpr);
    const object = eval(jsexpr);
    return object ? stringToNewUTF8(object.toString()) : object;
  });

cl_object js_eval(cl_object expr) {
  const char *cexpr = ecl_base_string_pointer_safe
    (ecl_null_terminated_base_string(expr));
  char* result = js_eval_inner(cexpr);
  /* FIXME release the source string  */
  cl_object res = wecl_cstring_to_string_or_nil(result);
  free(result);
  return res;
}

EM_ASYNC_JS(char *, js_wait_inner, (const char *cexpr), {
    jsexpr = Module.UTF8ToString(cexpr);
    const response = await eval(jsexpr);
    const result = await response.text();
    return stringToNewUTF8(result);
  });

cl_object js_wait(cl_object expr) {
  const char * cexpr= ecl_base_string_pointer_safe
    (ecl_null_terminated_base_string(expr));
  char *result = js_wait_inner(cexpr);
  /* FIXME release the source string  */
  cl_object res = wecl_cstring_to_string_or_nil(result);
  free(result);
  return res;
}

/* Evals that allow JS and Lisp objects cross the call barrier. */
cl_object js_call(cl_object expr) {
  const char *cexpr = ecl_base_string_pointer_safe
    (ecl_null_terminated_base_string(expr));
  cl_index i = EM_ASM_INT({
      jsexpr = Module.UTF8ToString($0);
      const object = eval(jsexpr);
      return wecl_ensure_object(object);
    }, cexpr);
  cl_object tag = ecl_make_keyword("JS-REF");
  return ecl_make_foreign_data(tag, 0, (void *)i);
}

/* Associate lisp object index with js reference. */
cl_object js_save(cl_object obj) {
  cl_index i = EM_ASM_INT({
      self = new cl_object_ref();
      return self.id;
    });
  cl_object tag = ecl_make_keyword("OBJECT");
  return ecl_make_foreign_data(tag, 0, (void *)i);
}

cl_object js_drop(cl_object ref) {
  EM_ASM({
      wecl_delete_object($0);
    }, ref->foreign.data);
  return ECL_NIL;
}

/* js reference to lisp string */
cl_object js_load_str(cl_object ref) {
  const char *result = (const char *)EM_ASM_PTR({
      const object = wecl_search_object($0);
      return object ? stringToNewUTF8(object.toString()) : object;
    }, ref->foreign.data);
  return wecl_cstring_to_string_or_nil(result);
}

cl_object js_load_int(cl_object ref) {
  const cl_fixnum result = EM_ASM_INT({
      return wecl_search_object($0);
    }, ref->foreign.data);
  return ecl_make_fixnum(result);
}

/* Yielding */

/* XXX when we call emscripten_sleep(0) from inside javascript eval (i.e by
   invoking lisp callback), this call corrupts the stack and things break. */
cl_object js_yield() {
  emscripten_sleep(0);
  return ECL_NIL;
}

cl_object js_sleep(cl_object ms) {
  if(ECL_FIXNUMP(ms)) {
    emscripten_sleep(ecl_fixnum(ms));
  } else {
    FEerror("JS-SLEEP: ~a is not a fixnum.", 1, ms);
  }
  return ECL_NIL;
}

/* Ad-hod accessors */

EM_ASYNC_JS(char *, js_read_inner, (), {
    return new Promise(resolve => read_promise =
                       function(cmd) {
                         c_cmd = stringToNewUTF8(cmd);
                         read_promise = null;
                         read_promise_var = null;
                         return resolve(c_cmd);
                       });
  });

cl_object js_read() {
  char *result = js_read_inner();
  cl_object res = wecl_cstring_to_string_or_nil(result);
  free(result);
  return res;
}

/* Intermediate hacks */
EM_JS(void, js_test_inner, (void *ptr, cl_index len), {
    wecl_test = new Uint8Array(Module.HEAPU8.buffer, ptr, len);
    console.log("buffer is " + wecl_test);
  });

cl_object js_test(cl_object arg1, cl_object arg2) {
  js_test_inner(arg1->vector.self.b8, arg1->vector.fillp);
  return ECL_NIL;
}

cl_object js_show(cl_object reference) {
  return ECL_NIL;
}

cl_object js_mptr(cl_object tag, cl_object ptr)
{
  return ecl_make_foreign_data(tag, 0, (void *)ecl_fixnum(ptr));
}

cl_object wecl_late(cl_object param)
{
  /* extern void init_lib_mcclim_sdl2(cl_object); */
  /* ecl_init_module(NULL, init_lib_mcclim_sdl2); */

  /* extern cl_object init_smoke_sdl2(cl_object); */
  /* extern cl_object free_smoke_sdl2(cl_object); */
  /* if(param==ECL_T) init_smoke_sdl2(param); */
  /* else             free_smoke_sdl2(param); */

  return ECL_NIL;
}

/* misplaces dffi calls */
/* cl_object si_call_cfun(cl_narg, cl_object fun, cl_object return_type, cl_object arg_types, cl_object args, ...) */
/* { ecl_internal_error("yoo dawg"); } */

void wecl_boot() {
  cl_object aux;
  printf("Booting WECL, date: " __DATE__ ", time: " __TIME__ ".\n");

  cl_boot(0, NULL);

  cl_eval(c_string_to_object("(load \"packages.lisp\")"));
  cl_eval(c_string_to_object("(load \"utilities.lisp\")"));

  /* Simple eval funcitons (sync and async) */
  aux = ecl_make_symbol("JS-EVAL", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_eval, 1);

  aux = ecl_make_symbol("JS-WAIT", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_wait, 1);

  /* Sync eval that returns js references */
  aux = ecl_make_symbol("JS-CALL", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_call, 1);

  /* Object registry */
  aux = ecl_make_symbol("JS-SAVE", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_save, 1);

  aux = ecl_make_symbol("JS-DROP", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_drop, 1);

  aux = ecl_make_symbol("JS-LOAD-STR", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_load_str, 1);

  aux = ecl_make_symbol("JS-LOAD-INT", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_load_int, 1);

  /* Various helpers */
  aux = ecl_make_symbol("JS-READ", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_read, 0);

  /* Yielding control */
  aux = ecl_make_symbol("JS-YIELD", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_yield, 0);

  aux = ecl_make_symbol("JS-SLEEP", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_sleep, 1);

  /* Testing functions */
  aux = ecl_make_symbol("JS-TEST", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_test, 2);

  aux = ecl_make_symbol("JS-SHOW", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_show, 1);

  aux = ecl_make_symbol("JS-MPTR", "EU.TURTLEWARE.WECL/JS");
  ecl_def_c_function(aux, js_mptr, 2);

  cl_eval(c_string_to_object("(load \"wecl.lisp\")"));
  cl_eval(c_string_to_object("(load \"jsapi/core.lisp\")"));
  cl_eval(c_string_to_object("(load \"jsapi/dom.lisp\")"));

  /* This is a function that is used to perform a late init triggered by the
     user call (i.e when the repl is available). It is for testing. */
  aux = ecl_make_symbol("WECL-LATE", "EU.TURTLEWARE.WECL/IMPLEMENTATION");
  ecl_def_c_function(aux, wecl_late, 1);

  /* Initialize your libraries here, so they can be used in user scripts. */
  /* extern void init_lib_HELLO_LISP(cl_object); */
  /* ecl_init_module(NULL, init_lib_HELLO_LISP); */

#ifdef ECL_MCCLIM
  extern void init_lib_mcclim_null(cl_object);
  ecl_init_module(NULL, init_lib_mcclim_null);
#endif

  cl_eval(c_string_to_object("(load \"script-loader.lisp\")"));

  /* cl_shutdown(); */
}

void wecl_eval (char *cstring) {
  cl_eval(cl_read_from_string(1, wecl_cstring_to_string_or_nil(cstring)));
}

cl_fixnum wecl_call (cl_fixnum fun, char *args) {
  cl_object tramp = ecl_make_symbol("CALL-LFUN", "EU.TURTLEWARE.WECL/IMPLEMENTATION");
  cl_object v1 = ecl_make_fixnum(fun);
  cl_object v2 = c_string_to_object(args);
  cl_object ret = cl_funcall(3, tramp, v1, v2);
  return (cl_fixnum)ret->foreign.data;
}

/* This doesn't work because Emscripten can't into varargs. There is an issue[1]
   opened in 2017 to support this, but a "stale bot" closed it (haa!):

   Alternatives:
   1. pass arrays[2] (problematic, requires byte arrays or emscripten heap)
   2. explicit trampolines wecl_call1, wecl_call2 etc (tiresome and limited)
   3. embrace the evaluator and use it like wecl_call(6, "1,2,3,4,5")

   Until we switch to WASI we are going to use the option 3.

   [1] https://github.com/emscripten-core/emscripten/issues/5563
   [2] https://github.com/Planeshifter/emscripten-examples/tree/master/01_PassingArrays */
cl_fixnum wecl_test (cl_fixnum num, ...) {
  va_list args;
  int sum = 0;
  printf("args %i\n", num);
  va_start(args, num);
  for(int i=0; i<num; i++) {
    cl_fixnum arg = va_arg(args, cl_fixnum);
    printf("%i=%i\n", i, arg);
    sum+=arg;
  }
  va_end(args);
  return sum;
}
