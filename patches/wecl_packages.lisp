;;;; packages.lisp ---- Package definition for WECL

;; this is a patch of
;; https://fossil.turtleware.eu/wecl/file?name=Code/packages.lisp
;; original author: Daniel Kochmański
;;
;; What is patched:
;; + WECL/JS nicknames for EU.TURTLEWARE.WECL/JS
;; + WECL/IMPL exports functions
;; + WECL/DOM nicknames and exported symbols

;;; An early package for C bindings initialized in wecl.c.
;;; This package also contains all symbols interned from JS.
(defpackage "EU.TURTLEWARE.WECL/JS"
  (:use)
  (:nicknames "WECL/JS")
  (:export
   ;; Execution
   "JS-EVAL" "JS-WAIT" "JS-CALL"

   ;; Object registry
   "JS-LOAD-STR" "JS-LOAD-INT"
   "JS-SAVE" "JS-DROP"

   ;; Various helpers
   "JS-READ"

   ;; Yielding control
   "JS-YIELD" "JS-SLEEP"

   ;; Testing functions
   "JS-TEST" "JS-SHOW" "JS-MPTR"))

;;; The integration of Lisp and the Document Object Model. Whenever possible we
;;; should try to reuse CLIM protocols for future ports.
;;;
;;; Everything exported here is read by jsapi/dom.lisp in the implementation
;;; package, so thanks to :USE these symbols become a part of the DOM namespace
;;; (i.e DOM:querySelector) instead of being interned in the implementation
;;; package. Every class, getter, accessor and method defined in that file has
;;; an entry here -- keep this list in sync with jsapi/dom.lisp.
;;;
;;; Two remarks:
;;; - JS names are case sensitive, so jsapi/dom.lisp reads them with vertical
;;;   bars (i.e |addEventListener|) -- names below are not upcased.
;;; - the "nullable type" notation (i.e |Node*|) is documentation only and is
;;;   not exported.
(defpackage "EU.TURTLEWARE.WECL/DOM"
  (:use)
  (:nicknames "WECL/DOM")
  (:export
   ;; Utils
   "DEFINE-DOM-CLASS"

   ;; EventTarget
   "EventTarget" "addEventListener" "removeEventListener" "dispatchEvent"

   ;; Node
   "Node" "textContent" "baseURI" "isConnected" "ownerDocument" "parentNode"
   "childNodes" "firstChild" "lastChild" "nextSibling" "previousSibling"
   "cloneNode" "appendChild" "removeChild" "replaceChild" "isSameNode"
   "insertBefore"

   ;; Document
   "Document" "activeElement" "body" "head" "characterSet" "childElementCount"
   "children" "documentElement" "documentURI" "title" "createElement"
   "elementFromPoint" "getElementById" "querySelector" "querySelectorAll"
   "getSelection"

   ;; Element
   "Element" "attributes" "classList" "className" "id" "innerHTML"
   "outerHTML" "setAttribute" "getAttribute" "replaceChildren"
   "setHTML" "setHTMLUnsafe" "toggleAttribute"

   ;; HTMLElement
   "HTMLElement" "innerText"

   ;; Selection
   "Selection" "anchorNode" "anchorOffset" "direction" "focusNode"
   "focusOffset" "isCollapsed" "rangeCount" "type" "collapseToEnd"
   "collapseToStart" "containsNode" "selectAllChildren"

   ;; Event
   "Event" "bubbles" "cancelable" "composed" "currentTarget"
   "defaultPrevented" "eventPhase" "isTrusted" "srcElement" "target"
   "timeStamp" "type" "composedPath" "preventDefault"
   "stopImmediatePropagation" "stopPropagation"

   ;; Event (eventPhase constants)
   "NONE" "CAPTURING_PHASE" "AT_TARGET" "BUBBLING_PHASE"

   ;; UIEvent
   "UIEvent" "detail" "sourceCapabilities" "view"

   ;; MouseEvent
   "MouseEvent" "altKey" "button" "buttons" "clientX" "clientY" "ctrlKey"
   "metaKey" "movementX" "movementY" "offsetX" "offsetY" "pageX" "pageY"
   "relatedTarget" "screenX" "screenY" "shiftKey" "getModifierState"

   ;; WheelEvent
   "WheelEvent" "deltaX" "deltaY" "deltaZ" "deltaMode"

   ;; DragEvent
   "DragEvent" "dataTransfer"

   ;; PointerEvent
   "PointerEvent" "altitudeAngle" "azimuthAngle" "persistentDeviceId"
   "pointerId" "width" "height" "pressure" "tangentialPressure" "tiltX"
   "tiltY" "twist" "pointerType" "isPrimary" "getCoalescedEvents"
   "getPredictedEvents"

   ;; TouchEvent
   "TouchEvent" "changedTouches" "targetTouches" "touches"

   ;; FocusEvent
   "FocusEvent"

   ;; KeyboardEvent
   "KeyboardEvent" "code" "isComposing" "key" "location" "repeat"

   ;; InputEvent
   "InputEvent" "data" "inputType" "isCompositing" "getTargetRanges"

   ;; CompositionEvent
   "CompositionEvent"

   ;; Events with no bindings (yet)
   "AnimationEvent" "AudioProcessingEvent" "BeforeUnloadEvent" "BlobEvent"
   "ClipboardEvent" "CloseEvent" "CustomEvent" "DeviceMotionEvent"
   "DeviceOrientationEvent" "ErrorEvent" "FontFaceSetLoadEvent"
   "FormDataEvent" "GamepadEvent" "HashChangeEvent" "HIDInputReportEvent"
   "IDBVersionChangeEvent" "MediaStreamEvent" "MessageEvent" "MutationEvent"
   "OfflineAudioCompletionEvent" "PageTransitionEvent"
   "PaymentRequestUpdateEvent" "PopStateEvent" "ProgressEvent"
   "RTCDataChannelEvent" "RTCPeerConnectionIceEvent" "StorageEvent"
   "SubmitEvent" "TimeEvent" "TrackEvent" "TransitionEvent"
   "WebGLContextEvent" "ExtendableEvent" "FetchEvent"

   ;; Interface types referenced in the signatures above (not defined yet).
   ;; They are always coerced as :JS-REF, the symbols are exported so that the
   ;; type names are readable in the DOM namespace.
   "NodeList" "DocumentFragment" "HTMLCollection" "NamedNodeMap" "DOMTokenList"
   "DataTransfer" "TouchList" "StaticRange" "WindowProxy"
   "InputDeviceCapabilities"))

;;; The implementation package brings all protocols in a single namespace and
;;; should be used by all files in this repository.
(defpackage "EU.TURTLEWARE.WECL/IMPLEMENTATION"
  (:use "CL" "EU.TURTLEWARE.WECL/JS" "EU.TURTLEWARE.WECL/DOM")
  (:nicknames "WECL/IMPL")
  (:local-nicknames ("G" #+(or ecl clasp clisp) "GRAY"
                         #+ccl "CCL"
                         #+sbcl "SB-GRAY"
                         #+(or cmu scl) "EXT"
                         #+abcl "GRAY-STREAMS"
                         #+mezzano "MEZZANO.GRAY"
                         #+lispworks "STREAM"
                         #+allegro "EXCL")
                    #-ecl ("SI"  "EU.TURTLEWARE.WECL/IMPLEMENTATION")
                    #-ecl ("EXT" "EU.TURTLEWARE.WECL/IMPLEMENTATION"))
  (:export
   ;; lowlevel
   "JS-LOAD-URL" "JS-LOAD-TXT"
   "JS-CALL*" "JS-EVAL*" "JS-WAIT*"
   "CALL-JS-VAL" "CALL-JS-ARG" 

   ;; stream
   "*JS-CONSOLE*"

   ;; js define api
   "DEFINE-JS-FUNCTION" "DEFINE-JS-METHOD" "DEFINE-JS-GETTER"
   "DEFINE-JS-SETTER" "DEFINE-JS-ACCESSOR" "DEFINE-JS-CONSTANT"
   "DEFINE-JS-VARIABLE" "DEFINE-JS-OBJECT" "JS-CALLBACK"
   "LAMBDA-JS-CALLBACK" "DEFINE-JS-CALLBACK" "DEFINE-JS-SCRIT"

   ;; js function
   "MAP-NODES" "WECL-LCALL" "WECL-LPREP" "FOR-EACH"

   ;; js variable
   "[DOCUMENT]"))

;;;;; packages.lisp ends here
