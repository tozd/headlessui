import type { ComponentPublicInstance, Ref } from 'vue';
type AsElement<T extends HTMLElement | ComponentPublicInstance> = (T extends HTMLElement ? T : HTMLElement) | null;
export declare function dom<T extends HTMLElement | ComponentPublicInstance>(ref?: Ref<T | null>): AsElement<T> | null;
export declare function isNode(element: unknown): element is Node;
export declare function isElement(element: unknown): element is Element;
export declare function isHTMLElement(element: unknown): element is HTMLElement;
export declare function isHTMLorSVGElement(element: unknown): element is HTMLOrSVGElement & Element;
export declare function isHTMLIframeElement(element: unknown): element is HTMLIFrameElement;
export {};
